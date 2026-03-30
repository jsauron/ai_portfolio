# frozen_string_literal: true

class PagesController < ApplicationController
  def home
  end

  def experiences
  end

  def contact
  end

  def send_contact
    # Anti-spam (champ caché)
    return redirect_to contact_path if params[:company].present?

    # Validation
    if params[:name].blank? || params[:email].blank? || params[:message].blank?
      redirect_to contact_path, alert: "Tous les champs sont obligatoires."
      return
    end

    # Envoi email
    ContactMailer.contact_email(
      params[:name],
      params[:email],
      params[:message]
    ).deliver_later

    redirect_to contact_path, notice: "Message envoyé ! Je reviens vers vous rapidement."
  end
end
