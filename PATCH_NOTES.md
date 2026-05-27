# Az-Jobs Combined Patch Notes

## What was changed

- Added visible start blips for all main jobs:
  - Amazon
  - Garbage
  - GoPostal
  - Taxi
  - Money Truck
  - Chop Shop
  - Coffee Job
  - Drug Traffic
  - Log Job
  - Miner
  - Tow Job
- Added shared ground-safe NPC spawning in `shared/jobcore_client.lua`.
- Added shared static blip helper in `shared/jobcore_client.lua`.
- Expanded multiple location pools to reduce repetition.
- Added more detailed job flow to the lighter jobs:
  - Amazon now requires loading/scanning before route departure.
  - GoPostal now requires sorting trays before departure.
  - Taxi now requires cab/meter prep before dispatch fares unlock.
  - Money Truck now requires a pre-run secure/briefing step.
- Added more route flavor text and route metadata for Amazon and GoPostal.

## Notes

This patch focuses on reliability, route readability, spawn safety, and making the jobs feel less repetitive.
Runtime was sanity-checked by delimiter validation, but it was not live-tested inside a running FiveM server from this environment.
