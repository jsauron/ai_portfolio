# frozen_string_literal: true

class ContactMailer < ApplicationMailer
  default to: "sauron.jeanne@gmail.com" # 👉 mets ton email ici

  def contact_email(name, email, message)
    @name = name
    @email = email
    @message = message

    mail(
      from: "noreply@jeannesauron.com",
      reply_to: email,
      subject: "Nouveau message depuis ton portfolio"
    )
  end
end
