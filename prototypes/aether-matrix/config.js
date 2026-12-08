// PROTOTYPE - NOT FOR PRODUCTION
// Question: does a short, absurd scene make 'fix it at the source, not in the report' stick, because the player watches the damage travel downstream?
// Date: 2026-12-08
// Every tuning value lives here, each with value, min, max and step. The game reads them live
// through tune.<name> (index.html); the tweak panel, an add-on, writes them back here.
window.CONFIG = {
  seed: 1, // every gameplay random call reads rng(), seeded from this (or ?seed= in the address)
  volume: { value: 0.5, min: 0, max: 1, step: 0.05 },
  music_volume: { value: 0.35, min: 0, max: 1, step: 0.05 },   // music level against the sound effects
  text_speed: { value: 52, min: 10, max: 200, step: 2 },        // letters per second at "normal"
  slack_start: { value: 16, min: 0, max: 40, step: 1 },         // hours of spare time before launch
  wrong_check_cost: { value: 2, min: 0, max: 8, step: 0.5 },    // hours lost running a check that finds nothing
  wrong_check_cap: { value: 3, min: 0, max: 10, step: 1 },      // wrong checks per case that cost time
  patch_cost: { value: 1, min: 0, max: 8, step: 0.5 },          // hours: a downstream patch is quick
  source_cost: { value: 3, min: 0, max: 8, step: 0.5 },         // hours: a source fix is slower, once
  recur_cost: { value: 6, min: 0, max: 16, step: 0.5 },         // hours when an error that was only corrected comes back
  otis_bonus: { value: 4, min: 0, max: 12, step: 1 },           // hours Otis saves you when he understood
  fire_start: { value: 30, min: 0, max: 60, step: 1 },          // percent of bad data at the start (data quality = 100 minus this)
  fire_per_case: { value: 8, min: 0, max: 25, step: 1 },        // percent of bad data added when a new incident starts
  fire_patch_dip: { value: 8, min: 0, max: 30, step: 1 },       // percent of bad data a corrected report relieves, for now
  fire_guess_dip: { value: 12, min: 0, max: 30, step: 1 },      // percent a workaround rule relieves, for now
  fire_source_drop: { value: 25, min: 0, max: 50, step: 1 },    // percent a source fix removes, for good
  fire_back_patch: { value: 18, min: 0, max: 40, step: 1 },     // percent when a corrected error returns
  fire_back_guess: { value: 22, min: 0, max: 40, step: 1 },     // percent when a workaround error returns
  fixes_for_best: { value: 3, min: 1, max: 4, step: 1 },        // source fixes (of 4) for the best endings
  convince_needed: { value: 2, min: 1, max: 3, step: 1 },       // right answers (of 3) to win the Director
  cascade_seconds: { value: 5, min: 2, max: 9, step: 0.5 },     // length of the cascade animation
  skip_after: { value: 1, min: 0, max: 3, step: 0.5 },          // seconds before a cascade can be skipped
};
