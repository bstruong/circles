# frozen_string_literal: true

email = ENV.fetch("CIRCLES_SEED_EMAIL", "owner@circles.local")
password = ENV.fetch("CIRCLES_SEED_PASSWORD", "password123")

user = User.find_or_initialize_by(email: email)
user.password = password
user.password_confirmation = password
user.save!

Employment::SeedDefaultStageTemplate.new.call

puts "Seeded Circles operator: #{email} / (CIRCLES_SEED_PASSWORD or password123)"
