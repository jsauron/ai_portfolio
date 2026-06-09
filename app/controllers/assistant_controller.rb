class AssistantController < ApplicationController
  helper_method :catalog_crud_enabled?

  def index
    session.delete(:assistant_catalog_ctx)
    @catalog_products = CatalogProduct.includes(demo_order_items: :demo_order).order(:category, :name)
    @demo_orders = DemoOrder.includes(demo_order_items: :catalog_product).order(created_at: :desc)
    @catalog_categories = CatalogProduct.distinct_categories
    @catalog_product = CatalogProduct.new
    @demo_order_statuses = DemoOrder.distinct_statuses
    @demo_order = DemoOrder.new(
      carrier: DemoOrder::KNOWN_CARRIERS.first,
      status: @demo_order_statuses.first
    )
  end

  def create_catalog_product
    unless catalog_crud_enabled?
      redirect_to assistant_path, alert: "Action non autorisée." and return
    end

    attrs = catalog_product_params.to_h
    price_euros = params.dig(:catalog_product, :price_euros).to_s.tr(",", ".").to_f
    attrs[:price_cents] = (price_euros * 100).round
    week_ca_euros = params.dig(:catalog_product, :week_revenue_euros).to_s.tr(",", ".").to_f
    attrs[:week_revenue_cents] = (week_ca_euros * 100).round
    attrs[:week_units] ||= 0
    attrs[:conversion_rate] ||= 0

    cats = CatalogProduct.distinct_categories
    if cats.any? && attrs[:category].present? && !cats.include?(attrs[:category])
      redirect_to assistant_path, alert: "Choisis une catégorie parmi celles du catalogue." and return
    end

    @catalog_product = CatalogProduct.new(attrs)

    if @catalog_product.save
      redirect_to assistant_path, notice: "Produit #{@catalog_product.sku} ajouté au catalogue."
    else
      redirect_to assistant_path, alert: @catalog_product.errors.full_messages.to_sentence
    end
  end

  def destroy_catalog_product
    unless catalog_crud_enabled?
      redirect_to assistant_path, alert: "Action non autorisée." and return
    end

    product = CatalogProduct.find(params[:id])
    sku = product.sku
    product.destroy!
    redirect_to assistant_path, notice: "Produit #{sku} retiré du catalogue."
  rescue ActiveRecord::RecordNotFound
    redirect_to assistant_path, alert: "Produit introuvable."
  end

  def create_demo_order
    unless catalog_crud_enabled?
      redirect_to assistant_path, alert: "Action non autorisée." and return
    end

    product_id = params.dig(:demo_order, :catalog_product_id)
    qty = params.dig(:demo_order, :quantity).to_i
    product = CatalogProduct.find_by(id: product_id)

    unless product && qty.positive?
      redirect_to assistant_path, alert: "Choisis un produit et une quantité valides." and return
    end

    if qty > product.stock_quantity
      redirect_to assistant_path, alert: "Stock insuffisant pour #{product.sku} (#{product.stock_quantity} dispo)." and return
    end

    attrs = demo_order_params.to_h
    allowed_statuses = DemoOrder.distinct_statuses
    if attrs[:status].present? && !allowed_statuses.include?(attrs[:status])
      redirect_to assistant_path, alert: "Statut de commande invalide." and return
    end

    order_number = nil
    DemoOrder.transaction do
      order = DemoOrder.new(attrs)
      order.eta = Date.current + 5.days
      order.save!
      order_number = order.order_number
      DemoOrderItem.create!(demo_order: order, catalog_product: product, quantity: qty)
    end
    redirect_to assistant_path, notice: "Commande #{order_number} créée."
  rescue ActiveRecord::RecordInvalid => e
    redirect_to assistant_path, alert: e.record.errors.full_messages.to_sentence
  end

  def chat
    user_input = params[:message].presence || params.dig(:assistant, :message).to_s.strip
    return render json: { reply: "Message vide." }, status: :unprocessable_entity if user_input.blank?
    return unless verify_turnstile_json!

    result = AssistantChatService.call(
      user_input: user_input,
      session_ctx: session[:assistant_catalog_ctx]
    )
    session[:assistant_catalog_ctx] = result.session_ctx
    render json: { reply: result.reply }, status: result.http_status
  end

  private

  def catalog_crud_enabled?
    Rails.env.development? || Rails.env.test? || ENV["ASSISTANT_CATALOG_CRUD"].to_s == "true"
  end

  def catalog_product_params
    h = params.require(:catalog_product).permit(
      :name, :category, :stock_quantity, :style_tags,
      :week_units, :conversion_rate
    )
    h[:week_units] = h[:week_units].presence&.to_i || 0
    h[:conversion_rate] = h[:conversion_rate].presence&.to_f || 0
    h
  end

  def demo_order_params
    params.require(:demo_order).permit(
      :carrier, :status, :destination_city
    )
  end
end
