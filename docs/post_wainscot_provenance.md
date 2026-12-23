# 怀声镇 / 邮电线务间 · 青灰墙裙

用途：Godot 3D 物体底色，不是宣传图、模型、法线或整屋渲染。原作方式：在本次项目中通过 OpenAI 原生图像生成，未使用第三方照片、扫描件、商标或外部采样。可在此项目中复用；不宣称为实拍扫描、CC0 或独占版权。

母版：post_wainscot_albedo_master.png，RGB，1254×1254。运行时：post_wainscot_albedo.webp，sRGB，768×768，34,734 bytes；由母版作 Lanczos 下采样和 WebP quality 89 编码。SHA-256：e84cfe4697bee415516fceb5c17c1cf42294370be716940253ca75979d8cc55f。

场景位置：scripts/sets/post_office.gd::_shell，既有四块墨青墙裙；每面共用一份材质。建议白色 tint，金属度 0，粗糙度 0.85，约每1–1.3米重复并生成 mipmaps。不要占用楼面/天花/文本标牌，不改变碰撞。不将颜色反相伪称实测 roughness/normal。

原始制作提示：

Create exactly one square 1:1 seamless repeating game texture, orthographic surface material base color/albedo for the painted interior lower wall of a late-1990s / 2003 Chinese small-town Jianghan postal exchange. Entire image is one uninterrupted surface sample spanning 1 metre, NOT a room or a photograph of a prop. Dignified old institutional 'postal' grey-jade teal matte distemper paint on lime-plastered masonry; main tone around muted sRGB #55736a, small chalky areas blending toward #71847a, occasional pinhead abrasions exposing subdued warm grey lime undercoat. Attractive close-reading realistic material, subtle irregular fine trowel drag, soft patches from years of cotton-sleeve rubbing and cleaning, slightly uneven pigment and isolated tiny scratches. Deliberately very restrained and near-uniform: keep 94% dusty green paint intact, true random multiscale grain, no obvious unique central feature or big peeling islands. Period atmosphere from material only. Entire frame evenly diffusely lit, de-lit PBR base colour only, zero baked specular/directional lighting/shadows/AO/vignette, no perspective, no raised 3D motifs, no doors/furniture/borders/floor/ceiling/dado line, NO text, logos, posters, symbols, people, signs, instructions, grids, tile divisions or watermarks. All four boundaries to match continuation horizontally and vertically, no dark edges, across edges same frequency and tone. Professional environmental art swatch filling full frame, fine documentary detail.
