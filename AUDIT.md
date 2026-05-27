# Combined resource notes

What was done:
- merged worker jobs into one resource
- added centralized module toggles
- embedded shared job helpers for framework-safe money/job checks
- added a single parent NUI page that forwards messages to module UIs

What is strongest in this pack:
- amazon
- garbage
- gopostal
- taxi
- moneytruck

What was ported from legacy resources:
- chopshop
- coffeejob
- drugtraffic
- logjob
- miner
- pedrob
- towjob

Runtime note:
This pack was structurally merged and cleaned up for a single-resource layout, but it was not live-tested inside your server from here. The legacy-ported modules may still need gameplay tuning after you drop them into your stack.
