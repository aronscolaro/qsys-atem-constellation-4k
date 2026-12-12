# ATEM and Q-SYS Core commissioning checklist

## Preparation

- [ ] Schedule a maintenance window or prepare an output disconnected from the audience.
- [ ] Confirm IP reachability and record Core OS and ATEM firmware versions.
- [ ] Record Program, Preview, transitions, FTB, AUX, and keyer states.
- [ ] Keep ATEM Software Control or the physical panel available for recovery.

## Synchronization and feedback

- [ ] Run the read-only inspection with the configured switcher address.
- [ ] Install the plugin and add it to a Q-SYS Designer design in Emulate.
- [ ] Confirm `Connected and synchronized` and `DeviceSupported = true`.
- [ ] Compare all inputs, AUX routes, keyers, and Program/Preview with the ATEM.
- [ ] Check reconnect handling on an isolated test network.

## Controls

- [ ] Test Preview, Program, and transitions during the maintenance window.
- [ ] Verify FTB, each AUX, and the On Air and Next Transition controls. Restore the initial settings.
- [ ] Run a known test macro and verify its outcome.
- [ ] Run on the Core and confirm the selected interface, reconnection, and at least 30 minutes of operation.

## Closeout

- [ ] Restore the initial Program, Preview, AUX, keyer, transition, and FTB states.
- [ ] Record the plugin version, SHA-256 checksum, and results.
