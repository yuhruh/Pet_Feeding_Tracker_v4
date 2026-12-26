# The monthly list of current prices for a pet's favorite kibbles.
class KibblePriceMailer < ApplicationMailer
  helper KibblePricesHelper

  def monthly_report(check)
    @check = check
    @pet = check.pet
    @user = @pet.owner

    I18n.with_locale(@user.message_language) do
      @petname = @pet.petname.split(" ").map(&:capitalize).join(" ")
      @page_url = pet_kibble_prices_url(@pet, locale: I18n.locale)
      mail(to: @user.email_address, subject: t(".subject", petname: @petname))
    end
  end
end
