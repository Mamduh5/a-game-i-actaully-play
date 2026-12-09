# Perfect Vessel motion sources

Each cut has its own original painting, directional guides and transparent sheets in its `source` directory. Rows read left to right. A locomotion sheet contains twelve consecutive drawings in a four-column grid. The suffix is the travel sector, clockwise in the Studio selector from south toward southeast. The unsuffixed `walk.png` is southeast. The four rows of each cardinal or diagonal attack sheet follow the same order in 90-degree steps. Columns represent preparation, commitment, release and recovery. The acting sheet holds four idle variations, four Siphon Pulse keys, two impact keys and two alternate delivery keys.

To rebuild a painted sheet, run `python source/pack.py . graft walk3` from the `perfect_vessel` directory with Pillow installed. Replace the cut and sheet names as needed. The script registers deposits of pigment at each wrist in the dedicated attack masters, removes the guide color and writes the packing receipt and editable body landmarks. After packing all sheets, run `python source/manual-landmarks.py .` to apply the hand corrections and Anchorite's replacement west row. Run `python source/support_soles.py .` to track heel strike through toe-off and `python source/stride_bases.py .` to isolate the travelling pelvis and legs used during independently aimed attacks. Import the project through the repository's managed importer. Rebind the manifest to the new source revision before reviewing it in the Studio.

Each landmark row contains the anatomical right wrist, left wrist, equipment depth flag, pelvis and stance sole, in 320 × 256 cell coordinates. Bow grip follows the left palm and the nock reaches the right hand before release. The moving attack compositor joins the aimed torso to the travelling legs at the pelvis. The candidate script sets its own cycle duration. Standing, walking and attacking use separate source sheets.

### Verify the checked-in masters

From the root of the managed art checkout, run the following PowerShell commands. This workstation uses Python 3.13.12 and Pillow 12.3.0 at the path shown. The verifier rebuilds from each cut's original sheets in a fresh storage lease and compares each result with its committed-study counterpart. It writes a JSON receipt outside the scratch directory. The retained handoff receipt matched 76 motion atlases and three socket files byte-for-byte.

```powershell
$pillowPython = 'C:\Users\mamdu\miniconda3\python.exe'
$proof = Join-Path (Resolve-Path '..\..') ('AWP-01.1\rebuild-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
$verifier = 'dev/art_studio/candidates/perfect_vessel/source/verify_rebuild.py'
python -B tools/storage.py run batch --task 'AWP-01.1 H01 source rebuild' --role writer --project . --output $proof --bytes "$proof=536870912" --bytes "$env:APPDATA=67108864" -- $pillowPython -B $verifier (Join-Path $proof 'comparison.json')
```

The original whole-figure painting lives at `<cut>/source/generation.png`. The comparison painting is `<cut>/design.png`. The rebuild measures motion atlases and their landmark data. The independent registry check additionally verifies the input hashes of the runtime paintings, scripts, imports and all other bound resources.
