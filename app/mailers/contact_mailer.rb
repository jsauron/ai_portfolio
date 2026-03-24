class ContactMailer < ApplicationMailer
  default to: "tonemail@gmail.com" # 👉 mets ton email ici

  def contact_email(name, email, message)
    @name = name
    @email = email
    @message = message

    mail(
      from: email,
      subject: "Nouveau message depuis ton portfolio"
    )
  end
end
