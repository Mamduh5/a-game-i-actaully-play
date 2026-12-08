# STYLE-01B editable art

The court uses a floodgate palette of sea green, copper, limestone and blue slate. Garnet cloth identifies the Undying, warm ivory and verdigris identify the Acrobat, and cool violet with a pale fold identifies the Conductor. Watchers carry pink slate and amber eyes. Orange is reserved in combat for hostile warnings. The local bench uses the INT-02 45-degree perspective, production floor and Watcher placements.

- `limestone.png` and `alder.png` are the original ImageGen outputs loaded by the terrain and alder cards. `prompts.json` retains the exact generation prompts and selected output names. Shader blending, mirror tiling, root placement and draw order are independent editable layers.
- `reeds.svg`, `regulator.svg` and `sail.svg` are hand-authored editable path masters. Each major contour, pigment mass, fold and trim lives in its own path.
- `figure.gd` is the editable polygon and joint master for all four figures and three weapons. Paint layers are local to their joints and use a common colour register. `poses.gd` contains the normalized key lists and their interpolation. `player_figure.gd` maps the starter authority's visible cues to pose playback.
- `court.gdshader` contains the terrain pigment mixtures. `ink.gd` contains the paint layers, alpha envelopes and placement for every combat effect. All non-generated shape and pose masters were authored directly in this branch.

The generated images were used as individual scene materials. The actor artwork, instrument and effect shapes were authored directly in the project. Character identities follow the INT-02 owner-approved designs.
