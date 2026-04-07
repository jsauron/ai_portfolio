# frozen_string_literal: true

module UrbanAssist
  class MessagesController < UrbanAssist::BaseController
    def create
      content = params.dig(:message, :content).to_s.strip
      return redirect_to urban_assist_root_path(chat_id: params[:chat_id]) if content.blank?

      @chat = if params[:chat_id].present?
                urban_assist_chats.find(params[:chat_id])
              else
                urban_assist_chats.build
              end

      @message = @chat.messages.build(message_params)
      @message.role = "user"

      if @chat.new_record? || @chat.title.blank?
        @chat.title = @message.content.truncate(50)
      end

      @chat.save! if @chat.new_record?
      @message.save!

      result = UrbanAssist::LlmChatService.call(
        chat: @chat,
        user_message: @message,
        user_content: content
      )

      session[:urban_assist_suggested_commune_ids] =
        if result.commune_ids.present?
          Commune.where(id: result.commune_ids).pluck(:id)
        else
          []
        end

      @chat.messages.create!(
        content: result.assistant_content,
        role: "assistant"
      )

      redirect_to urban_assist_root_path(chat_id: @chat.id)
    end

    private

    def message_params
      params.require(:message).permit(:content, :role)
    end
  end
end
