# frozen_string_literal: true

class PagesController < ApplicationController
  def home
    @home_project_benchmark = home_project_by_title("Benchmark Ecommerce")
    @home_project_assistant = home_project_by_title("AI Shopping Assistant")
    @home_project_urban = home_project_by_title("Urban Assist")
    @home_project_cinemap = home_project_by_title("CinéMap")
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

  private

  def home_project_by_title(title)
    Project.find_by(title: title)
  rescue ActiveRecord::ActiveRecordError => e
    Rails.logger.warn("Projet home indisponible (#{title}) : #{e.class} - #{e.message}")
    nil
  end
end
