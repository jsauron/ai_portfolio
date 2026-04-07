# frozen_string_literal: true

module UrbanAssist
  class BaseController < ApplicationController
    include UrbanAssistVisitorScoping

    helper UrbanAssistHelper
  end
end
