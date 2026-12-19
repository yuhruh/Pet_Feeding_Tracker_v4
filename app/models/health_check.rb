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
end
