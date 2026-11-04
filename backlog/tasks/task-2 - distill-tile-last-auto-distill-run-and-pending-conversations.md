---
id: task-2
title: "Distill tile: last auto-distill run and pending conversations"
status: In Progress
assignee: [claude-se]
created_date: 2026-11-04
updated_date: 2026-11-04
labels: [panel]
dependencies: []
---

## Description

Show the distill-auto job state (~/.aura-distill/data/auto/status.json): last run, pending conversations per profile, failures. Hidden when the file is absent.

## Acceptance Criteria

- [ ] Tile reads status.json without forking a process on the timer
- [ ] Tile hidden when status.json is absent
- [ ] Refresh button rescans

## Handoff

- 2026-11-04 14:11Z · claude-se · main: claimed. Next: Add DistillTile to Panel.swift reading status.json

## Evidence

## Final Summary
