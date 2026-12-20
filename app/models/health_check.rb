class HealthCheck < ApplicationRecord
  belongs_to :pet

  # The form's sections, by body system, and the values in each, in report order.
  # Every value column is in exactly one section (test/models/health_check_test.rb).
  FORM_SECTIONS = {
    blood: %i[rbc hct hgb mcv mch mchc rdw retic retic_hgb wbc neu lym mono eos baso plt mpv pct],
    kidney: %i[crea bun phos],
    liver: %i[alt alkp ggt tbil],
    protein: %i[tp alb glob],
    electrolytes: %i[na k cl ca osm_cal],
    sugar_fat: %i[glu chol],
    pancreas: %i[amyl lipa fpl2],
    heart: %i[fbnp],
    infections: %i[felv fiv]
  }.freeze
  SECTION_EMOJI = { blood: "🩸", kidney: "🫘", liver: "🟤", protein: "🥚", electrolytes: "🧂",
                    sugar_fat: "🍬", pancreas: "🧪", heart: "❤️", infections: "🦠" }.freeze
  # Written results (Positive / Negative, a test's wording), not numbers.
  TEXT_FIELDS = %i[fbnp felv fiv].freeze
  VALUE_FIELDS = FORM_SECTIONS.values.flatten.freeze

  # Reference ranges for cats, [low, high], in each value's unit. The written results
  # (TEXT_FIELDS) and Osm Calc have none.
  REFERENCE_RANGES = {
    rbc: [ 6.54, 12.20 ], hct: [ 30.3, 52.3 ], hgb: [ 9.8, 16.2 ], mcv: [ 35.9, 53.1 ], mch: [ 11.8, 17.3 ],
    mchc: [ 28.1, 35.8 ], rdw: [ 15.0, 27.0 ], retic: [ 3.0, 50.0 ], retic_hgb: [ 13.2, 20.8 ], wbc: [ 2.87, 17.02 ],
    neu: [ 2.30, 10.29 ], lym: [ 0.92, 6.88 ], mono: [ 0.05, 0.67 ], eos: [ 0.17, 1.57 ], baso: [ 0.01, 0.26 ],
    plt: [ 151, 600 ], mpv: [ 11.4, 21.6 ], pct: [ 0.17, 0.86 ],
    crea: [ 0.8, 2.4 ], bun: [ 16, 36 ], phos: [ 3.1, 7.5 ],
    alt: [ 12, 130 ], alkp: [ 14, 111 ], ggt: [ 0, 4 ], tbil: [ 0.0, 0.9 ],
    tp: [ 5.7, 8.9 ], alb: [ 2.2, 4.0 ], glob: [ 2.8, 5.1 ],
    na: [ 150, 165 ], k: [ 3.5, 5.8 ], cl: [ 112, 129 ], ca: [ 7.8, 11.3 ],
    glu: [ 74, 159 ], chol: [ 65, 225 ],
    amyl: [ 500, 1500 ], lipa: [ 100, 1400 ], fpl2: [ 0, 3.5 ]
  }.freeze

  # The organs on the reports page (the picture's hotspots and the chips) and the values
  # each one shows; a value can show under several. "All" shows every value, by FORM_SECTIONS.
  ORGANS = {
    liver: %i[glu tp alb alt alkp chol ggt bun tbil],
    kidney: %i[crea bun phos ca alb glob chol],
    pancreas: %i[glu crea phos alb alt alkp ca chol ggt tbil amyl lipa fpl2],
    stomach: %i[tp alb bun],
    heart: %i[fbnp],
    blood: %i[rbc hct hgb mcv mch mchc rdw retic retic_hgb wbc neu lym mono eos baso plt mpv pct],
    other: %i[felv fiv]
  }.freeze
  ORGAN_EMOJI = { all: "📋", liver: "🟤", kidney: "🫘", pancreas: "🧪", stomach: "🍽️", heart: "❤️", blood: "🩸", other: "🦠" }.freeze

  # :high or :low when a value is outside its reference range; nil when it's in it, blank or has no range.
  def self.range_status(field, value)
    low, high = REFERENCE_RANGES[field.to_sym]
    return if low.nil? || value.blank?

    number = value.to_f
    if number > high then :high
    elsif number < low then :low
    end
  end

  # The section of FORM_SECTIONS a value belongs to.
  def self.section_of(field)
    FORM_SECTIONS.find { |_section, fields| fields.include?(field.to_sym) }&.first
  end
end
