module Atelier
  class BusinessFeedsController < FeedsController
    def show
      render json: ::BusinessMetrics.feed
    end
  end
end
