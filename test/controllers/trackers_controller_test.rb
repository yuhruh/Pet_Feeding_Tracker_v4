require "test_helper"

class TrackersControllerTest < ActionDispatch::IntegrationTest
  setup do
    log_in_as(users(:one))
    @pet = pets(:one)
    @tracker = @pet.trackers.create(date: "2026-01-01", feed_time: "10:02", hungry: "💖 Yes, eat right away",
    come_back_to_eat: "21:29, 00:24, 4:46", food_type: "Wet", brand: "Ciao", description: "imc-222 果凍杯 鮪魚+雞肉+干貝 x3",
    amount: 105, left_amount: 40, total_ate_amount: 65)
    # @user = User.create(email_address: "example@email.com", password: "password", password_confirmation: "password", username: "John Doe", timezone: "Asia/Taipei")
    # post session_url, params: { email_address: @user.email_address, password: "password" }
  end

  test "the new-feeding form offers this household's wet foods, not another household's" do
    pets(:two).trackers.create!(date: "2026-01-01", feed_time: "09:00", food_type: "Wet", brand: "Weruva", description: "Mideast feast", amount: 85)

    get new_pet_tracker_url(@pet)
    assert_response :success
    wet_foods = JSON.parse(css_select("[data-controller=tracker-form]").first["data-tracker-form-wet-foods-value"])
    assert_equal [ { "description" => "imc-222 果凍杯 鮪魚+雞肉+干貝", "amount" => 105.0, "date" => "2026/01/01" } ], wet_foods["ciao"]
    assert_not_includes wet_foods.keys, "weruva"
  end

  test "should get index" do
    get pet_trackers_url(@pet)
    assert_response :success
  end

  test "the pager shows above the meal list and below it" do
    11.times { |i| @pet.trackers.create!(date: "2026-01-02", feed_time: "09:#{10 + i}", food_type: "wet", brand: "Ciao", description: "Tuna cup", amount: 30) }
    get pet_trackers_url(@pet, per_page: 10)

    %w[top bottom].each do |place|
      assert_select "#pager_#{place} select#per_page_#{place}[name=per_page] option[selected][value='10']"
      assert_select "#pager_#{place} .pagination a[href*='page=2']"
      assert_select "#pager_#{place}", text: /Displaying Trackers/
    end
    assert_select "#pager_top ~ #meal_list"
    assert_select "#meal_list ~ #pager_bottom"
  end

  test "searching keeps the chosen per page, and choosing per page keeps the search" do
    get pet_trackers_url(@pet, per_page: 50)
    get pet_trackers_url(@pet, brand: "Ciao", range: "30")
    assert_select "form:has(input[name=brand]) input[type=hidden][name=per_page][value='50']"
    assert_select "form:has(input[name=brand]) input[type=hidden][name=range][value='30']"
    assert_select "select[name=per_page] option[selected][value='50']"
    assert_select "form:has(select[name=per_page]) input[type=hidden][name=brand][value='Ciao']"
    assert_select "a[href*='range=7'][href*='brand=Ciao']" # per page stays in the session
  end

  test "the one search box looks in the brand, description and note at once" do
    @pet.trackers.create!(date: "2026-01-02", feed_time: "09:00", food_type: "kibble", brand: "Orijen", description: "Six fish", amount: 30, total_ate_amount: 30)
    @pet.trackers.create!(date: "2026-01-03", feed_time: "09:00", food_type: "kibble", brand: "Acana", description: "Wild coast", amount: 30, total_ate_amount: 30, note: "vomited the fish skin")

    get pet_trackers_url(@pet, q: "fish", per_page: 50)
    assert_response :success
    assert_match(/orijen/i, response.body)
    assert_match(/acana/i, response.body)
    assert_no_match(/imc-222/i, response.body)

    get pet_trackers_url(@pet, q: "果凍杯", per_page: 50)
    assert_match(/imc-222/i, response.body)
    assert_no_match(/orijen/i, response.body)

    # % is a letter, not a wildcard.
    get pet_trackers_url(@pet, q: "%", per_page: 50)
    assert_select "#meal_list [id^='tracker_']", count: 0
  end

  test "exporting while searching exports only what the search found" do
    @pet.trackers.create!(date: "2026-01-02", feed_time: "09:00", food_type: "kibble", brand: "Orijen", description: "Six fish", amount: 30, total_ate_amount: 30)

    get pet_trackers_url(@pet, q: "fish")
    assert_select "a[href=?]", pet_trackers_path(@pet, format: :csv, q: "fish"), text: /\(1\)/

    get pet_trackers_url(@pet, format: :csv, q: "fish")
    assert_match(/orijen/i, response.body)
    assert_no_match(/ciao/i, response.body)
  end

  test "meals waiting for their revisits or leftover are listed first under To finish" do
    waiting = @pet.trackers.create!(date: "2026-01-05", feed_time: "08:00", food_type: "wet", brand: "Axia", description: "Gold can", amount: 70)

    get pet_trackers_url(@pet, per_page: 50)
    assert_select "#meals_to_finish ##{ActionView::RecordIdentifier.dom_id(waiting)}"
    assert_select "#meals_to_finish", text: /#{I18n.t("trackers.index.status.needs_revisits")}/
    assert_select "#meals_2026-01-01 ##{ActionView::RecordIdentifier.dom_id(@tracker)}"
    assert_operator response.body.index("meals_to_finish"), :<, response.body.index("meals_2026-01-01")
  end

  test "each day heading splits the grams eaten into wet and dry" do
    @pet.trackers.create!(date: "2026-02-10", feed_time: "08:00", food_type: "Wet", brand: "Axia", description: "Gold can", amount: 50, total_ate_amount: 42.5, come_back_to_eat: "-", left_amount: 7.5)
    @pet.trackers.create!(date: "2026-02-10", feed_time: "12:00", food_type: "Kibble", brand: "Orijen", description: "Six fish", amount: 10, total_ate_amount: 10, come_back_to_eat: "-", left_amount: 0)
    @pet.trackers.create!(date: "2026-02-10", feed_time: "18:00", food_type: "Freeze-Dried", brand: "Wanmiao", description: "Duck", amount: 5, total_ate_amount: 5, come_back_to_eat: "-", left_amount: 0)
    @pet.trackers.create!(date: "2026-02-11", feed_time: "08:00", food_type: "Wet", brand: "Ciao", description: "Tuna", amount: 30, total_ate_amount: 30, come_back_to_eat: "-", left_amount: 0)

    get pet_trackers_url(@pet, range: "all", per_page: 50, locale: :en)
    mixed = css_select("h2").find { |h2| h2.text.include?("10 Feb") }.text.squish
    assert_includes mixed, "3 meals · wet 42.5 g · dry 15 g"
    assert_not_includes mixed, "g eaten"
    wet_only = css_select("h2").find { |h2| h2.text.include?("11 Feb") }.text.squish
    assert_includes wet_only, "1 meal · wet 30 g"
    assert_not_includes wet_only, "dry"
  end

  test "a year band starts each year's days, and each day heading carries its year" do
    travel_to Time.zone.local(2026, 12, 25, 12) do
      older = @pet.trackers.create!(date: "2025-12-21", feed_time: "18:40", food_type: "Wet", brand: "Ciao", description: "Gold can", amount: 70, total_ate_amount: 45, come_back_to_eat: "-", left_amount: 25)

      get pet_trackers_url(@pet, q: "Ciao", per_page: 50, locale: :en)
      assert_select "#year_2026", text: "2026"
      assert_select "#year_2025", text: "2025"
      body = response.body
      assert_operator body.index("year_2026"), :<, body.index("meals_2026-01-01")
      assert_operator body.index("meals_2026-01-01"), :<, body.index("year_2025")
      assert_operator body.index("year_2025"), :<, body.index("meals_2025-12-21")
      # The band scrolls away in a long list, so each day heading says its year too.
      assert_select "h2", text: /Thu · 1 Jan 2026/
      assert_select "h2", text: /Sun · 21 Dec 2025/

      get pet_trackers_url(@pet, q: "Ciao", per_page: 50, locale: "zh-TW")
      assert_select "#year_2025", text: "2025年"
      assert_select "h2", text: /2025年12月21日/

      # A page of only this year's meals still gets its band and years, Today included.
      older.destroy
      @pet.trackers.create!(date: "2026-12-25", feed_time: "08:00", food_type: "Wet", brand: "Ciao", description: "Tuna", amount: 30, total_ate_amount: 30, come_back_to_eat: "-", left_amount: 0)
      get pet_trackers_url(@pet, per_page: 50, locale: :en)
      assert_select "[id^='year_']", count: 1
      assert_select "#year_2026"
      assert_select "h2", text: /Today · 25 Dec 2026/
      assert_select "h2", text: /Thu · 1 Jan 2026/
    end
  end

  test "export offers the filtered records beside all of them only while a filter is on" do
    @pet.trackers.create!(date: "2026-01-02", feed_time: "09:00", food_type: "Kibble", brand: "Orijen", description: "Six fish", amount: 30, total_ate_amount: 30)

    get pet_trackers_url(@pet, range: "all", per_page: 50)
    assert_select "a[href=?]", pet_trackers_path(@pet, format: :csv), count: 1
    assert_select "a[href*='.csv?']", count: 0

    get pet_trackers_url(@pet, brand: "Ciao", per_page: 50)
    assert_select "a[href=?]", pet_trackers_path(@pet, format: :csv), count: 1
    assert_select "a[href=?]", pet_trackers_path(@pet, format: :csv, brand: "Ciao"), text: /\(1\)/

    get pet_trackers_url(@pet, format: :csv, brand: "Ciao")
    assert_match(/ciao/i, response.body)
    assert_no_match(/orijen/i, response.body)
    assert_match(/-trackers-filtered-/, response.headers["Content-Disposition"])

    get pet_trackers_url(@pet, format: :csv)
    assert_match(/orijen/i, response.body)
    assert_no_match(/filtered/, response.headers["Content-Disposition"])
  end

  test "should get new" do
    get new_pet_tracker_url(@pet)
    assert_response :success
  end

  test "should create tracker" do
    assert_difference("Tracker.count") do
      post pet_trackers_url(@pet), params: { tracker: { amount: @tracker.amount, brand: @tracker.brand, date: @tracker.date, description: @tracker.description, dry_food_id: @tracker.dry_food_id, favorite_score: @tracker.favorite_score, feed_time: @tracker.feed_time, food_type: @tracker.food_type, frequency: @tracker.frequency, hungry: @tracker.hungry, left_amount: @tracker.left_amount, love: @tracker.love, note: @tracker.note, pet_id: @tracker.pet_id, result: @tracker.result, total_ate_amount: @tracker.total_ate_amount, weight: @tracker.weight } }
    end

    per_page = 10 # Default per_page
    total_trackers = @pet.trackers.count
    expected_page = (total_trackers.to_f / per_page).ceil
    assert_redirected_to pet_trackers_url(@pet, page: expected_page > 1 ? expected_page : nil, locale: I18n.default_locale)
  end

  test "a feeding that throws away the bowl's leftover marks the last feeding and takes its full amount" do
    bag = dry_foods(:one)
    bag.update_columns(amount: 1000)
    Tracker.where(dry_food: bag).delete_all
    morning = @pet.trackers.create!(dry_food: bag, food_type: "kibble", brand: "brand", description: "kibble",
                                    date: "2026-10-21", feed_time: "08:00", amount: 25, left_amount: 14.5)
    evening = { dry_food_id: bag.id, food_type: "kibble", brand: "brand", description: "kibble", hungry: "eat_right_away",
                date: "2026-10-21", feed_time: "20:00", amount: 25 }

    post pet_trackers_url(@pet), params: { tracker: evening, discard_bowl_leftover: "1" }

    assert morning.reload.leftover_discarded?
    assert_equal 950, bag.reload.left_amount
  end

  test "a feeding that tops up the bowl leaves the last feeding's leftover counted" do
    bag = dry_foods(:one)
    bag.update_columns(amount: 1000)
    Tracker.where(dry_food: bag).delete_all
    morning = @pet.trackers.create!(dry_food: bag, food_type: "kibble", brand: "brand", description: "kibble",
                                    date: "2026-10-21", feed_time: "08:00", amount: 25, left_amount: 14.5)

    post pet_trackers_url(@pet), params: { tracker: { dry_food_id: bag.id, food_type: "kibble", brand: "brand", description: "kibble",
                                                      hungry: "eat_right_away", date: "2026-10-21", feed_time: "20:00", amount: 25 } }

    assert_not morning.reload.leftover_discarded?
    assert_equal 964.5, bag.reload.left_amount
  end

  test "a leftover entered for the last feeding is recorded on it and the new feeding tops it up" do
    bag = dry_foods(:one)
    bag.update_columns(amount: 1000)
    Tracker.where(dry_food: bag).delete_all
    morning = @pet.trackers.create!(dry_food: bag, food_type: "kibble", brand: "brand", description: "kibble",
                                    date: "2026-10-21", feed_time: "08:00", amount: 25)

    post pet_trackers_url(@pet), params: { last_feeding_left_amount: "14.5",
                                           tracker: { dry_food_id: bag.id, food_type: "kibble", brand: "brand", description: "kibble",
                                                      hungry: "eat_right_away", date: "2026-10-21", feed_time: "20:00", amount: 25 } }

    morning.reload
    assert_equal 14.5, morning.left_amount
    assert_equal 10.5, morning.total_ate_amount
    assert_equal 964.5, bag.reload.left_amount
  end

  test "a leftover above the last feeding's amount saves neither feeding" do
    bag = dry_foods(:one)
    Tracker.where(dry_food: bag).delete_all
    morning = @pet.trackers.create!(dry_food: bag, food_type: "kibble", brand: "brand", description: "kibble",
                                    date: "2026-10-21", feed_time: "08:00", amount: 25)

    assert_no_difference("Tracker.count") do
      post pet_trackers_url(@pet), params: { last_feeding_left_amount: "30",
                                             tracker: { dry_food_id: bag.id, food_type: "kibble", brand: "brand", description: "kibble",
                                                        hungry: "eat_right_away", date: "2026-10-21", feed_time: "20:00", amount: 25 } }
    end

    assert_response :unprocessable_entity
    assert_nil morning.reload.left_amount
  end

  test "a leftover already recorded on the last feeding is kept" do
    bag = dry_foods(:one)
    Tracker.where(dry_food: bag).delete_all
    morning = @pet.trackers.create!(dry_food: bag, food_type: "kibble", brand: "brand", description: "kibble",
                                    date: "2026-10-21", feed_time: "08:00", amount: 25, left_amount: 14.5)

    post pet_trackers_url(@pet), params: { last_feeding_left_amount: "3",
                                           tracker: { dry_food_id: bag.id, food_type: "kibble", brand: "brand", description: "kibble",
                                                      hungry: "eat_right_away", date: "2026-10-21", feed_time: "20:00", amount: 25 } }

    assert_equal 14.5, morning.reload.left_amount
  end

  # test "should show tracker" do
  #   get pet_tracker_url(@pet, @tracker)
  #   assert_response :success
  # end

  test "should get edit" do
    get edit_pet_tracker_url(@pet, @tracker)
    assert_response :success
  end

  test "the edit page opens Edit details only when one of the meal's details is wrong" do
    meal = @pet.trackers.create!(date: "2026-12-18", feed_time: "08:58", food_type: "wet", brand: "Ciao", description: "Tuna cup", amount: 70)

    get edit_pet_tracker_url(@pet, meal)
    assert_select "h1", "Finish meal"
    assert_select "#meal_summary details:not([open])"
    assert_select "input[type=radio][name='tracker[hungry]']", 3
    assert_select "input[type=radio][name='tracker[love]']", 3
    assert_select "input[type=hidden]#tracker_come_back_to_eat"

    patch pet_tracker_url(@pet, meal), params: { tracker: { left_amount: 80 } }
    assert_response :unprocessable_entity
    assert_select "#error-explanation"
    assert_select "#meal_summary details:not([open])"

    patch pet_tracker_url(@pet, meal), params: { tracker: { amount: 0, left_amount: 0 } }
    assert_response :unprocessable_entity
    assert_select "#meal_summary details[open]"
  end

  test "should update tracker" do
    patch pet_tracker_url(@pet, @tracker), params: { tracker: { come_back_to_eat: @tracker.come_back_to_eat, date: @tracker.date, description: @tracker.description, dry_food_id: @tracker.dry_food_id, favorite_score: @tracker.favorite_score, feed_time: @tracker.feed_time, food_type: @tracker.food_type, frequency: @tracker.frequency, hungry: @tracker.hungry, left_amount: @tracker.left_amount, love: @tracker.love, note: @tracker.note, pet_id: @tracker.pet_id, result: @tracker.result, total_ate_amount: @tracker.total_ate_amount, weight: @tracker.weight, page: 1 } }
    assert_redirected_to pet_trackers_url(@pet, page: 1, locale: I18n.default_locale)
  end

  test "should destroy tracker" do
    assert_difference("Tracker.count", -1) do
      delete pet_tracker_url(@pet, @tracker, page: 1)
    end

    assert_redirected_to pet_trackers_url(@pet, page: "1", locale: I18n.default_locale)
  end

  test "should import trackers from csv" do
    file = fixture_file_upload(Rails.root.join("test/fixtures/files/trackers.csv"), "text/csv")
    assert_difference("Tracker.count", 1) do
      post import_pet_trackers_url(@pet), params: { file: file }
    end
    assert_redirected_to pet_trackers_path(@pet)
    assert_equal I18n.t("trackers.import.notice", petname: @pet.petname.capitalize), flash[:notice]

    tracker = Tracker.last
    assert_equal Time.zone.parse("10:00").utc.strftime("%H:%M"), tracker.feed_time.utc.strftime("%H:%M")
  end

  # users(:one) is in Asia/Taipei: 00:20 is stored as 16:20 UTC and 09:25 as 01:25 UTC.
  test "the top tiles show today's wet and dry food beside yesterday's, with yesterday's meals and kibble and freeze-dried apart" do
    travel_to Time.utc(2026, 12, 18, 4, 0) do # noon in Taipei
      @pet.trackers.create!(date: "2026-12-18", feed_time: "08:00", food_type: "wet", brand: "Ciao", description: "Tuna cup", amount: 50, left_amount: 7.5, total_ate_amount: 42.5, come_back_to_eat: "09:00")
      @pet.trackers.create!(date: "2026-12-18", feed_time: "09:00", food_type: "kibble", brand: "Orijen", description: "Six fish", amount: 20, left_amount: 7, total_ate_amount: 13, come_back_to_eat: "10:00")
      @pet.trackers.create!(date: "2026-12-17", feed_time: "08:00", food_type: "wet", brand: "Ciao", description: "Tuna cup", amount: 60, left_amount: 0, total_ate_amount: 60, come_back_to_eat: "09:00")
      @pet.trackers.create!(date: "2026-12-17", feed_time: "18:00", food_type: "wet", brand: "Ciao", description: "Tuna cup", amount: 40, left_amount: 10, total_ate_amount: 30, come_back_to_eat: "19:00")
      @pet.trackers.create!(date: "2026-12-17", feed_time: "09:00", food_type: "kibble", brand: "Orijen", description: "Six fish", amount: 20, left_amount: 2, total_ate_amount: 18, come_back_to_eat: "10:00")
      @pet.trackers.create!(date: "2026-12-17", feed_time: "10:00", food_type: "freeze_dried", brand: "Ziwi", description: "Venison", amount: 5, left_amount: 0, total_ate_amount: 5, come_back_to_eat: "11:00")

      get pet_trackers_url(@pet, locale: :en)
      assert_response :success
      assert_select "#tile_wet_today", text: /Today\s+42\.5 g\s+\/ 50 g\s+85%/
      assert_select "#tile_wet_yesterday", text: /Yesterday\s+90 g\s+\/ 100 g\s+90%/
      assert_select "#tile_wet", text: /Yesterday 2 meals/
      assert_select "#tile_dry_today", text: /Today\s+13 g\s+\/ 20 g\s+65%/
      assert_select "#tile_dry_yesterday", text: /Yesterday\s+23 g\s+\/ 25 g\s+92%/
      assert_select "#tile_dry", text: /Yesterday kibble 18 g · freeze-dried 5 g/
    end
  end

  test "the food tiles say so when there were no meals yesterday" do
    travel_to Time.utc(2026, 12, 18, 4, 0) do
      get pet_trackers_url(@pet, locale: :en)
      assert_select "#tile_wet_yesterday", text: /Yesterday\s+0 g\s+—/
      assert_select "#tile_wet", text: /No meals yesterday/
      assert_select "#tile_dry", text: /No meals yesterday/
    end
  end

  test "index lists a day's feedings by local feed time, latest first" do
    create_finished_feedings_at("00:20", "09:25")
    get pet_trackers_url(@pet)
    assert_local_order "09:25", "00:20"
  end

  test "shared page lists a day's feedings by local feed time, latest first" do
    create_finished_feedings_at("00:20", "09:25")
    get shared_pet_trackers_url(share_token: @pet.share_token)
    assert_local_order "09:25", "00:20"
  end

  private
    def create_finished_feedings_at(*times)
      Time.use_zone(users(:one).timezone) do
        times.each do |time|
          @pet.trackers.create!(date: "2026-05-01", feed_time: time, food_type: "wet", brand: "Ciao", description: "Tuna", amount: 40, left_amount: 5, come_back_to_eat: "-")
        end
      end
    end

    # The times as listed: table cells on the share page, meal rows on the trackers page.
    def assert_local_order(earlier, later)
      assert_response :success
      list = response.body[(response.body.index('id="meal_list"') || 0)..]
      first, second = [ earlier, later ].map { |time| list =~ />\s*#{Regexp.escape(time)}\s*</ }
      assert first, "#{earlier} is listed"
      assert second, "#{later} is listed"
      assert_operator first, :<, second, "#{earlier} should be listed before #{later}"
    end
end
