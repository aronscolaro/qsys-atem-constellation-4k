# ATEM 1 M/E Constellation 4K Control Suite for Q-SYS

![Version 1.0.4](docs/badges/version.svg) ![Q-SYS Designer 10.5.1 F6](docs/badges/designer.svg) [![License GPLv3](docs/badges/license.svg)](LICENSE)

Switch ten SDI sources, route six AUX outputs and operate keyers and macros on a Blackmagic ATEM 1 M/E Constellation 4K over UDP.

[![Download Q-SYS ZIP](docs/badges/download.svg)](https://github.com/aronscolaro/qsys-atem-constellation-4k/raw/refs/heads/main/downloads/qsys-atem-constellation-4k.zip)　[SHA-256](downloads/SHA256SUMS.txt)　·　**Developed by Aron Scolaro**　·　[aronscolaro.com](https://aronscolaro.com)

![Constellation preview and program banks for ten inputs with transition controls](docs/images/atem-constellation-01-switcher.png)

Use **PVW** to stage the next source. The panel asks for an ATEM IP until you configure a target.

Set the switcher address in **Setup**. Check synchronization and model feedback before using **Cut** or **Auto**.

Extract the ZIP and install **Plugins/ATEM_1ME_Constellation_4K_Control_Suite.qplugx**. Keep one installed copy per plugin ID.

## Panels and properties

Captured in Q-SYS Designer 10.5.1 on Windows in local emulation (F6).

<details>
<summary>Connection properties</summary>

![Constellation IP, UDP port, frame rate and automatic connection settings](docs/images/atem-constellation-properties.png)

</details>

## Install

1. Extract the plugin package linked above and select the .qplugx in the Plugins folder.
2. Install it in the Q-SYS Designer plugins directory and restart Designer.
3. Add **Video → Blackmagic Design → ATEM 1 M/E Constellation 4K Control Suite**.
4. Enter the switcher's IPv4 address in **Setup**.
5. Confirm **Connected and synchronized** and `DeviceSupported = true` before using switcher controls.

## Plugin pages

| Page | Controls |
| --- | --- |
| Switcher | Program/Preview for ten inputs, Source IDs, Cut, Auto, Preview Transition, Mix, Dip, Wipe, DVE, Stinger, and Fade To Black. |
| Aux | Independent source selection and live feedback for AUX 1–6. |
| Keyers | On Air and Next Transition for four upstream keyers, plus On Air, Tie, Auto, and Rate for the downstream keyer. |
| Macros | Names, run and stop controls for slots 1–10, and status. |
| Setup | Connection, model, API version, topology, discovered sources, and diagnostics. |

Configure fill/cut sources, chroma, key type, masks, and DVE settings in ATEM Software Control. Fairlight audio controls are outside this release. Review a macro's contents before running it on a live switcher.

## Connection and properties

The plugin checks the UDP handshake, ATEM `InCm` synchronization marker, model, and topology. It discards packets from other endpoints and invalid sessions. Initial synchronization uses read-only protocol traffic.

| Property | Default | Purpose |
| --- | --- | --- |
| Default ATEM IP | Empty | Target switcher IPv4 address. |
| Default Local IP | Empty | Optional Core interface address. |
| ATEM Port | 9910 | Switcher UDP port. |
| Transition FPS | 30 | Converts transition frames to seconds and frames. |
| Auto Connect | Enabled | Connects when the design starts with a valid address. |
| Debug Level | Status | Controls diagnostic detail. |

Keep the Core and switcher on a controlled AV network. The plugin implements the binary ATEM protocol directly. The optional read-only CLI uses `atem-connection@3.9.0`.

## Build and test

Use Node.js 20 or later and npm.

~~~sh
npm ci
npm run check
npm run test:hardware:readonly -- --ip 192.0.2.150 --timeout-ms 12000
~~~

The build checks run the Lua design, protocol, and runtime tests, then verify the deterministic plugin in `dist/`. Edit the Lua modules in `src/`. Use the **Package Q-SYS plugin** workflow or `npm run build:qplugx` on Windows for an encrypted build.

Replace the example IPv4 address with the switcher address before running the hardware diagnosis. It prints identity, topology, Program/Preview, AUX routes, and source IDs without sending changes. See the [hardware checklist](docs/CORE_TEST_CHECKLIST.md) for commissioning.

## Credits

Developed by Aron Scolaro and Jota Soares, with support from Nova_XD Technology Experience and AVXP Experience.

## License

This project is licensed under the [GNU General Public License v3.0 only](LICENSE). See [NOTICE](NOTICE) for development attribution. When redistributing a version, preserve the notices and provide its corresponding source under GPLv3.
