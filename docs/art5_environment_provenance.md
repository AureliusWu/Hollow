# Huai Sheng, chapter 1: three production surface albedos

Each source was generated independently, on 2026-12-22, with native GPT image generation and an original text prompt (no source photos or downloaded third-party textures). Material swatches and diagnostic grids in the source archive are not gameplay screenshots. Existing character materials and evidence illustrations have not been replaced by this surface pass.

| New file | Actual problem and use | Runtime SHA-256 | Source PNG SHA-256 |
|---|---|---|---|
| `hs_timber_albedo.webp` | Previous camphor image used across wood and character leather. Environment only: pale, planed fir grain oriented vertically; no joint or paint is baked in. | `4df708d2b4b552d30ad3ab45859c460cd99fc31ae7bae32d98807a1a51101c3f` | `f55ca32e19c370773c93d6ae29d745bfa7395112071d6427ba51113659a95e7f` |
| `hs_concrete_albedo.webp` | Previous lime map depicts peeling plaster. Cast sand-and-aggregate: curb, plinth and sill. Intentional plaster and enamel stay separate. | `535a44a326f184380c14fdfddd5c9423452e8f29f14da0d6bd1e96f4e8fb15ce` | `1c221ef77a6a77282ce62110bbae5ad3dc9cb0cde46077fd120aa6cab9979f20` |
| `hs_flagstone_albedo.webp` | Previous road has heavy dark outlines. Hand-worn grey slabs with quieter joints; the rain shader still supplies puddles/roughness/ripples and reflection. | `6d3aeb85e68c9f70880b7f16898aeee099347a464a02f9d759c8ebb8e53acb66` | `ffb67bc17efea203b36c82ae0125b567cad51519549d5cc598a9edd2edcdc481` |

## Production and checks

Original: 1254×1254 opaque RGB PNG each; runtime: 1024×1024 sRGB RGB WebP, quality 93, Lanczos downsample (no upscaling). Only a 10 px band on opposite edges is averaged with a quadratic taper for continuity; no pseudo-normal or baked directional light was generated. Three runtime images together: 1,086,014 B. Original prompts and PNGs, four-by-four repeat checks, the processing script and hashes are in the separately bundled environment master archive.

Godot: repeat, mipmaps, anisotropic mip filtering for glancing views. Use per-object triplanar for wood, world triplanar for mineral construction. Examine the road in its existing world-coordinate wet shader. The generated road has six courses, so a 2.1 m repeat corresponds to ~35 cm course spacing. Verify actual shader settings and scale on the final scene.

| Texture | X/Y across repeat | X/Y internal adjacent samples |
|---|---:|---:|
| timber | [1.9, 2.1] | [8.91, 3.42] |
| concrete | [2.06, 2.12] | [10.77, 12.54] |
| flagstone | [1.97, 2.31] | [5.21, 6.57] |

Average absolute differences are in 8-bit RGB units after WebP decode. This catches obvious boundary discontinuity, not visible repetition or feature scale. Inspect the 4×4 proof and walk the in-game street in both lit and haunted states. Do not interpret this statistic as scene verification.

## Sources consulted

- Local study notes 02 (Godot 3D scene/performance) and 04 (AI art and asset pipeline): inspect physical material and world coverage rather than increasing image resolution alone; use runtime engine lighting.
- [Godot 4.7: Standard Material 3D, triplanar mapping and sampling](https://docs.godotengine.org/en/4.7/tutorials/3d/standard_material_3d.html#triplanar-mapping).

## Exact generation prompts

### timber

One square flat physically-based sRGB albedo texture for Huai Sheng, a mundane early-2000s Chinese small town south of the Yangtze. Edge-to-edge orthographic reconstructed material scan, with every edge matching seamlessly if repeated on a square grid. No perspective, no directional lighting, no ambient occlusion, no shadows, no reflections, no objects or borders, no text or signage; no pre-baked lights. Authored physical surface marks, modest contrast and no unique signature marks, no vignette, no film grain or general grunge overlay. Aim for a grounded understated analogue film production design in actual gameplay. Show only a single material, no labels, montage, panels or sample swatches. Fine straight longitudinal grain of planed aged Chinese fir timber for market stall posts and old doorframes, grain runs vertically along image top-to-bottom. Mid-light desaturated grey beige taupe with slightly warm pale worn fibers, low macro contrast, subtle variations in grain thickness and a few broken fibers but no huge knots. A section of the solid surface with no separate planks, seams, bolts, painted edges or shadows. Neutral enough to tint different woodwork, avoid red, yellow or honey varnish. A square sample represents about one meter. Close enough to see authentic fiber variation. No saw marks across the grain.

### concrete

One square flat physically-based sRGB albedo texture for Huai Sheng, a mundane early-2000s Chinese small town south of the Yangtze. Edge-to-edge orthographic reconstructed material scan, with every edge matching seamlessly if repeated on a square grid. No perspective, no directional lighting, no ambient occlusion, no shadows, no reflections, no objects or borders, no text or signage; no pre-baked lights. Authored physical surface marks, modest contrast and no unique signature marks, no vignette, no film grain or general grunge overlay. Aim for a grounded understated analogue film production design in actual gameplay. Show only a single material, no labels, montage, panels or sample swatches. Close, tactile scan of alluvial sand-and-aggregate cast concrete used for old village street curb tops, window sills and building footings. The square represents about one meter. Fine sand and occasional small embedded quartz flecks (2–5 mm) and tiny pinholes grouped naturally. Uniformly aged matte mineral mid-light pale taupe grey, very slightly buff; subtly mottled but no broad stains, cracks, color bands, painted strokes, join lines or exposed giant gravel. Not pebbled terrazzo and not flat plaster. Preserve fine edge definition. Nothing shiny.

### flagstone

One square flat physically-based sRGB albedo texture for Huai Sheng, a mundane early-2000s Chinese small town south of the Yangtze. Edge-to-edge orthographic reconstructed material scan, with every edge matching seamlessly if repeated on a square grid. No perspective, no directional lighting, no ambient occlusion, no shadows, no reflections, no objects or borders, no text or signage; no pre-baked lights. Authored physical surface marks, modest contrast and no unique signature marks, no vignette, no film grain or general grunge overlay. Aim for a grounded understated analogue film production design in actual gameplay. Show only a single material, no labels, montage, panels or sample swatches. Top-down sample of the walking surface of an old Chinese county market street: hand-worn local grey-blue sedimentary flagstone slabs set in staggered mostly horizontal rows. This 3.5-meter-square repeat contains about 6 to 7 courses of moderately elongated stones, each about a palm to knee length and 0.3–0.5m across, varied slightly. Edges have small corner wear; only thin slightly darker muted grey sandy joints, NO black keylines. Quiet mineral grain and gently rubbed center areas, few small pale mineral inclusions. Medium-light, muted soft grey with very faint warm/blue tonal variation. Uniform dry matte albedo; the game shader adds all water, reflections and local variation, do not paint anything wet or glossy. Avoid perfect checkered pattern, gaping gaps, large cracks, moss and growing plants.
