# frozen_string_literal: true

#
# Seeds realistic Billetto-style events into the local database.
# Safe to re-run — uses find_or_create_by! so no duplicates are created.
#
# Usage:
#   bin/rails db:seed            # seed all events below
#   bin/rails db:seed COUNT=5   # seed only the first N events
#
# To wipe and re-seed from scratch:
#   bin/rails db:reset           # drops, recreates, migrates, then seeds

require "time"

SEED_EVENTS = [
  {
    external_id: "seed_001",
    title: "Indie Folk Night",
    description: "<p>An intimate evening of indie folk music featuring three local artists. Expect stripped-back acoustic sets, candlelight, and cosy vibes at one of Copenhagen's most beloved small venues.</p>",
    state: "published",
    starts_at: Time.utc(2026, 12, 5, 19, 0),
    ends_at: Time.utc(2026, 12, 5, 22, 30),
    url: "https://billetto.dk/e/indie-folk-night",
    image_url: "https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?w=800&auto=format",
    currency: "DKK",
    venue: { "name" => "Rust", "city" => "Copenhagen", "country" => "DK" },
    organiser: { "id" => "org_1", "name" => "Copenhagen Live" }
  },
  {
    external_id: "seed_002",
    title: "Tech Meetup: Rails & Beyond",
    description: "<p>Monthly gathering for Ruby/Rails developers in Berlin. Lightning talks, open Q&A, and networking over beers. All skill levels welcome — bring your laptop and your curiosity!</p>",
    state: "published",
    starts_at: Time.utc(2026, 12, 8, 18, 30),
    ends_at: Time.utc(2026, 12, 8, 21, 0),
    url: "https://billetto.de/e/tech-meetup-rails",
    image_url: "https://images.unsplash.com/photo-1540575467063-178a50c2df87?w=800&auto=format",
    currency: "EUR",
    venue: { "name" => "Factory Berlin", "city" => "Berlin", "country" => "DE" },
    organiser: { "id" => "org_2", "name" => "Berlin.rb" }
  },
  {
    external_id: "seed_003",
    title: "Jazz Under the Stars",
    description: "<p>An outdoor jazz concert with the city skyline as backdrop. Featuring a rotating cast of Scandinavian jazz legends and rising stars. Bring a blanket, grab a glass of wine, and lose yourself in the music.</p>",
    state: "published",
    starts_at: Time.utc(2026, 12, 12, 20, 0),
    ends_at: Time.utc(2026, 12, 12, 23, 30),
    url: "https://billetto.dk/e/jazz-under-stars",
    image_url: "https://images.unsplash.com/photo-1415201364774-f6f0bb35f28f?w=800&auto=format",
    currency: "DKK",
    venue: { "name" => "Amager Strandpark", "city" => "Copenhagen", "country" => "DK" },
    organiser: { "id" => "org_3", "name" => "Jazz Nights CPH" }
  },
  {
    external_id: "seed_004",
    title: "Yoga & Mindfulness Retreat",
    description: "<p>A one-day urban retreat combining morning yoga, breathwork, and guided meditation. Suitable for complete beginners and seasoned practitioners alike. All equipment provided.</p>",
    state: "published",
    starts_at: Time.utc(2026, 12, 14, 9, 0),
    ends_at: Time.utc(2026, 12, 14, 17, 0),
    url: "https://billetto.dk/e/yoga-mindfulness-retreat",
    image_url: "https://images.unsplash.com/photo-1506126613408-eca07ce68773?w=800&auto=format",
    currency: "DKK",
    venue: { "name" => "Frederiksberg Have", "city" => "Copenhagen", "country" => "DK" },
    organiser: { "id" => "org_4", "name" => "Still Mind Studio" }
  },
  {
    external_id: "seed_005",
    title: "Street Food Festival",
    description: "<p>Over 40 food stalls representing cuisines from every corner of the globe. From Korean BBQ to Peruvian ceviche, there's something to satisfy every palate. Live cooking demonstrations all day long.</p>",
    state: "published",
    starts_at: Time.utc(2026, 12, 19, 11, 0),
    ends_at: Time.utc(2026, 12, 21, 20, 0),
    url: "https://billetto.dk/e/street-food-festival-2026",
    image_url: "https://images.unsplash.com/photo-1567521464027-f127ff144326?w=800&auto=format",
    currency: "DKK",
    venue: { "name" => "Reffen", "city" => "Copenhagen", "country" => "DK" },
    organiser: { "id" => "org_5", "name" => "Reffen Events" }
  },
  {
    external_id: "seed_006",
    title: "Figma to Code: Design Systems Workshop",
    description: "<p>Hands-on full-day workshop bridging the gap between design and engineering. Learn to build scalable design systems, generate React components from Figma tokens, and ship faster with Storybook.</p>",
    state: "published",
    starts_at: Time.utc(2026, 12, 20, 9, 30),
    ends_at: Time.utc(2026, 12, 20, 17, 30),
    url: "https://billetto.dk/e/figma-to-code-workshop",
    image_url: "https://images.unsplash.com/photo-1558655146-9f40138edfeb?w=800&auto=format",
    currency: "DKK",
    venue: { "name" => "SPACE10", "city" => "Copenhagen", "country" => "DK" },
    organiser: { "id" => "org_6", "name" => "Nordic UX Collective" }
  },
  {
    external_id: "seed_007",
    title: "New Year's Eve Gala",
    description: "<p>Ring in 2027 in style at Copenhagen's most anticipated gala. Expect a black-tie evening with a 7-course dinner, live orchestra, champagne toasts at midnight, and fireworks over the harbour.</p>",
    state: "published",
    starts_at: Time.utc(2026, 12, 31, 18, 30),
    ends_at: Time.utc(2027, 1, 1, 2, 0),
    url: "https://billetto.dk/e/new-years-eve-gala-2027",
    image_url: "https://images.unsplash.com/photo-1467810563316-b5476525c0f9?w=800&auto=format",
    currency: "DKK",
    venue: { "name" => "Tivoli Concert Hall", "city" => "Copenhagen", "country" => "DK" },
    organiser: { "id" => "org_7", "name" => "Tivoli Events" }
  },
  {
    external_id: "seed_008",
    title: "Photography Masterclass: Street & Urban",
    description: "<p>Join award-winning photographer Lena Kvist for an immersive day on the streets of Copenhagen. Learn composition, light, and storytelling. Bring your camera — any body or lens will do.</p>",
    state: "published",
    starts_at: Time.utc(2027, 1, 10, 10, 0),
    ends_at: Time.utc(2027, 1, 10, 16, 0),
    url: "https://billetto.dk/e/photography-masterclass-urban",
    image_url: "https://images.unsplash.com/photo-1452587925148-ce544e77e70d?w=800&auto=format",
    currency: "DKK",
    venue: { "name" => "Nørrebro Streets", "city" => "Copenhagen", "country" => "DK" },
    organiser: { "id" => "org_8", "name" => "Lens & Light Collective" }
  },
  {
    external_id: "seed_009",
    title: "Electronic Music Marathon",
    description: "<p>24 hours of uninterrupted electronic music across four rooms. Techno, house, ambient, and experimental sounds from 60+ DJs and live acts. This is the festival that never sleeps.</p>",
    state: "published",
    starts_at: Time.utc(2027, 1, 16, 20, 0),
    ends_at: Time.utc(2027, 1, 17, 20, 0),
    url: "https://billetto.dk/e/electronic-music-marathon",
    image_url: "https://images.unsplash.com/photo-1470229722913-7c0e2dbbafd3?w=800&auto=format",
    currency: "DKK",
    venue: { "name" => "Distortion Club", "city" => "Copenhagen", "country" => "DK" },
    organiser: { "id" => "org_9", "name" => "Distortion Events" }
  },
  {
    external_id: "seed_010",
    title: "Startup Pitch Night",
    description: "<p>Five early-stage startups pitch to a panel of active investors. Audience voting determines the People's Choice Award. Followed by an open networking session. Free for founders and investors.</p>",
    state: "published",
    starts_at: Time.utc(2027, 1, 22, 18, 0),
    ends_at: Time.utc(2027, 1, 22, 21, 30),
    url: "https://billetto.dk/e/startup-pitch-night-jan-2027",
    image_url: "https://images.unsplash.com/photo-1556761175-5973dc0f32e7?w=800&auto=format",
    currency: "DKK",
    venue: { "name" => "Copenhagen Fintech Hub", "city" => "Copenhagen", "country" => "DK" },
    organiser: { "id" => "org_10", "name" => "Nordic Startup Scene" }
  },
  {
    external_id: "seed_011",
    title: "Pottery for Beginners",
    description: "<p>Always wanted to try the wheel? This relaxed 3-hour workshop covers hand-building and wheel throwing basics. All clay and glazing materials provided. Walk away with your own creation.</p>",
    state: "published",
    starts_at: Time.utc(2027, 1, 25, 14, 0),
    ends_at: Time.utc(2027, 1, 25, 17, 0),
    url: "https://billetto.dk/e/pottery-beginners-jan",
    image_url: "https://images.unsplash.com/photo-1565193566173-7a0ee3dbe261?w=800&auto=format",
    currency: "DKK",
    venue: { "name" => "Ceramic Studio CPH", "city" => "Copenhagen", "country" => "DK" },
    organiser: { "id" => "org_11", "name" => "Clay & Co." }
  },
  {
    external_id: "seed_012",
    title: "Nordic Food & Wine Pairing",
    description: "<p>An exclusive 5-course tasting menu designed around Nordic seasonal ingredients, each course paired with a hand-selected natural wine. Presented by Michelin-starred chef Anders Møller.</p>",
    state: "published",
    starts_at: Time.utc(2027, 2, 5, 19, 0),
    ends_at: Time.utc(2027, 2, 5, 23, 0),
    url: "https://billetto.dk/e/nordic-food-wine-pairing",
    image_url: "https://images.unsplash.com/photo-1414235077428-338989a2e8c0?w=800&auto=format",
    currency: "DKK",
    venue: { "name" => "Restaurant Höst", "city" => "Copenhagen", "country" => "DK" },
    organiser: { "id" => "org_12", "name" => "Table Collective" }
  },
  {
    external_id: "seed_013",
    title: "Contemporary Dance Showcase",
    description: "<p>Four contemporary dance companies present world premiere works in a single evening. Blending modern movement, spoken word, and original soundscapes. A must-see for lovers of movement art.</p>",
    state: "published",
    starts_at: Time.utc(2027, 2, 12, 19, 30),
    ends_at: Time.utc(2027, 2, 12, 22, 0),
    url: "https://billetto.dk/e/contemporary-dance-showcase",
    image_url: "https://images.unsplash.com/photo-1508700115892-45ecd05ae2ad?w=800&auto=format",
    currency: "DKK",
    venue: { "name" => "Den Anden Opera", "city" => "Copenhagen", "country" => "DK" },
    organiser: { "id" => "org_13", "name" => "Move CPH" }
  },
  {
    external_id: "seed_014",
    title: "Climate Innovation Summit",
    description: "<p>Two days of panels, workshops, and demos focused on climate tech, circular economy, and sustainable urban design. Featuring speakers from 20 countries and exhibition space for 50 green companies.</p>",
    state: "published",
    starts_at: Time.utc(2027, 2, 18, 9, 0),
    ends_at: Time.utc(2027, 2, 19, 17, 0),
    url: "https://billetto.dk/e/climate-innovation-summit-2027",
    image_url: "https://images.unsplash.com/photo-1473448912268-2022ce9509d8?w=800&auto=format",
    currency: "DKK",
    venue: { "name" => "Bella Center", "city" => "Copenhagen", "country" => "DK" },
    organiser: { "id" => "org_14", "name" => "Green Future Foundation" }
  },
  {
    external_id: "seed_015",
    title: "Open Mic Comedy Night",
    description: "<p>Fresh material from 12 up-and-coming comedians competing for the audience's approval. English-friendly. Host: the inimitable Sofie Bang. Doors open at 7 pm, show at 8 pm sharp.</p>",
    state: "published",
    starts_at: Time.utc(2027, 2, 26, 20, 0),
    ends_at: Time.utc(2027, 2, 26, 22, 30),
    url: "https://billetto.dk/e/open-mic-comedy-night-feb",
    image_url: "https://images.unsplash.com/photo-1527224538127-2104bb71c51b?w=800&auto=format",
    currency: "DKK",
    venue: { "name" => "Jazzhouse Montmartre", "city" => "Copenhagen", "country" => "DK" },
    organiser: { "id" => "org_15", "name" => "Laugh Factory CPH" }
  },
  {
    external_id: "seed_016",
    title: "Half Marathon Copenhagen",
    description: "<p>Run 21 km through the most scenic parts of the city — harbour bridges, parks, and the old town. Chip timing, finisher medal, official results, and post-race brunch included in entry.</p>",
    state: "published",
    starts_at: Time.utc(2027, 3, 7, 8, 0),
    ends_at: Time.utc(2027, 3, 7, 13, 0),
    url: "https://billetto.dk/e/half-marathon-cph-2027",
    image_url: "https://images.unsplash.com/photo-1476480862126-209bfaa8edc8?w=800&auto=format",
    currency: "DKK",
    venue: { "name" => "City Hall Square", "city" => "Copenhagen", "country" => "DK" },
    organiser: { "id" => "org_16", "name" => "Copenhagen Road Races" }
  },
  {
    external_id: "seed_017",
    title: "Illustration & Zine Making",
    description: "<p>A casual Saturday workshop where you create your own hand-drawn mini zine from blank paper to stapled booklet in four hours. Bring your pens. Risograph printing demo included.</p>",
    state: "published",
    starts_at: Time.utc(2027, 3, 14, 11, 0),
    ends_at: Time.utc(2027, 3, 14, 15, 0),
    url: "https://billetto.dk/e/illustration-zine-making",
    image_url: "https://images.unsplash.com/photo-1513364776144-60967b0f800f?w=800&auto=format",
    currency: "DKK",
    venue: { "name" => "Politikens Hus", "city" => "Copenhagen", "country" => "DK" },
    organiser: { "id" => "org_17", "name" => "Print Collective" }
  },
  {
    external_id: "seed_018",
    title: "Vinyl Record Fair",
    description: "<p>Over 60 dealers from across Europe filling three rooms with second-hand and new vinyl — jazz, soul, krautrock, punk, classical, and rare local pressings. Free entry. Grab your crate-digging bags.</p>",
    state: "published",
    starts_at: Time.utc(2027, 3, 20, 10, 0),
    ends_at: Time.utc(2027, 3, 20, 17, 0),
    url: "https://billetto.dk/e/vinyl-record-fair-cph",
    image_url: "https://images.unsplash.com/photo-1543087903-1ac2364a7fef?w=800&auto=format",
    currency: "DKK",
    venue: { "name" => "Øksnehallen", "city" => "Copenhagen", "country" => "DK" },
    organiser: { "id" => "org_18", "name" => "Nordic Vinyl Club" }
  },
  {
    external_id: "seed_019",
    title: "AI & Product Design Conf",
    description: "<p>A one-day conference for product designers, PMs, and engineers working at the intersection of AI and human-centred design. 10 talks, 2 workshops, and an evening social. Lunch included.</p>",
    state: "published",
    starts_at: Time.utc(2027, 3, 25, 9, 0),
    ends_at: Time.utc(2027, 3, 25, 18, 30),
    url: "https://billetto.dk/e/ai-product-design-conf-2027",
    image_url: "https://images.unsplash.com/photo-1677442135703-1787eea5ce01?w=800&auto=format",
    currency: "DKK",
    venue: { "name" => "Industriens Hus", "city" => "Copenhagen", "country" => "DK" },
    organiser: { "id" => "org_19", "name" => "ProdDesign Meetups" }
  },
  {
    external_id: "seed_020",
    title: "Spring Garden Party",
    description: "<p>Welcome spring with live music, local craft beer, artisan food stalls, and a flower market in a historic walled garden. Family friendly. Kids activities from noon. Dogs welcome.</p>",
    state: "published",
    starts_at: Time.utc(2027, 4, 4, 12, 0),
    ends_at: Time.utc(2027, 4, 4, 20, 0),
    url: "https://billetto.dk/e/spring-garden-party-2027",
    image_url: "https://images.unsplash.com/photo-1464457312035-3d7d0e0c058e?w=800&auto=format",
    currency: "DKK",
    venue: { "name" => "Botanical Garden", "city" => "Copenhagen", "country" => "DK" },
    organiser: { "id" => "org_20", "name" => "Garden Social Club" }
  }
].freeze

limit = ENV.fetch("COUNT", SEED_EVENTS.size).to_i
events_to_seed = SEED_EVENTS.first(limit)

puts "\n== Seeding #{events_to_seed.size} events ==\n\n"

created = 0
updated = 0

events_to_seed.each do |attrs|
  record = Event.find_or_initialize_by(source: "billetto", external_id: attrs[:external_id])
  was_new = record.new_record?
  record.assign_attributes(attrs.except(:external_id).merge(last_synced_at: Time.current))
  record.save!

  if was_new
    puts "  Created  → #{record.external_id}: #{record.title}"
    created += 1
  else
    puts "  Updated  → #{record.external_id}: #{record.title}"
    updated += 1
  end
end

puts "\nDone! Created: #{created}, Updated: #{updated}, Total events: #{Event.count}\n\n"
