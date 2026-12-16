# 六关地图素材

## 竹林溪谷战役选关图

内置 ImageGen 生成的 [战役底图](campaign_valley.png) 仅用于选关。路线、关名、锁、星级和续玩标记由 Godot 按存档绘制。

**战役底图生成提示词**

Original full-bleed environment background artwork for a beautifully art-directed premium mobile fantasy tower defense game's illustrated overworld in a Chinese bamboo valley. Very wide landscape 16:9 aspect ratio. Birds-eye, steep elevated 3/4 aerial map perspective, no sky. Enchanting lush sunlit jade and mint bamboo groves, rounded stone peaks, bright cyan river meandering from a luminous cascade near upper middle through the right of the scene to bottom middle, tiny water ripples, apricot light shafting from top left, glowing specks, mist, rich blue teal shadows, luminous lime moss and honey green clearings. Strong graphic shape design with a handcrafted dimensional painterly stylized feel, crisp silhouettes, saturated color, soft ambient occlusion. Widescreen seamless single connected landmass all the way to edges. A sequence of six scenic places with gentle grassy open spaces at each, allow room for game UI to be added later. Upper LEFT little bamboo path with bamboo fence; TOP center pool below a waterfall; TOP RIGHT a distinct ornate old stone Chinese mountain gateway among bamboo; lower RIGHT an arched red wooden footbridge over the winding crystal turquoise creek; bottom center a misty marsh with lotus blossoms, lily pads and reeds; lower LEFT a lovely small traditional timber banana storehouse with golden thatched roofs, baskets of bananas and glowing red paper lanterns. Frame the outer corners with dense dark jade bamboo leaves. Harmonious coherent world, varied large and small details, broad quiet grass areas, playful scale like a miniature model. Pure illustration only. NO writing, no labels, no text or numbers, no map pins, no icons, no circular platforms, no dotted paths, no symbols, no borders, no user interface, no characters, no logos.

## 竹林远景与环境动效

内置 ImageGen 生成的 [竹林远景](bamboo_valley.png) 用于启动页、主菜单、3D 图鉴和战场外框。`garden_air.gd` 在运行时绘制飘叶、光点和水纹。`daylight.gdshader` 在已烘焙的关卡底图上补光。离线烘焙保留原色，自定义路线在运行时通过地形着色器补光。

**竹林远景生成提示词**

Original widescreen 16:9 high-end hand-painted fantasy landscape background illustration for a Chinese bamboo-valley adventure game. Beautifully art-directed luminous jade and teal bamboo grove at golden morning, crisp richly layered carved bark and dewy bamboo leaves framing far left and far right edges, overhead branches with a few glowing amber silk lanterns, soft diagonal honey sunbeams from upper left through foliage, delicate flecks of pollen and drifting leaves catching the light. Beyond the grove, layers of misty turquoise karst peaks, small elegant Chinese timber pavilion with sweeping upturned tiled roof on the right hillside, waterfalls descending into a clear calm blue-green stream, clusters of warm orange wildflowers and lush ferns on mossy boulders in the bottom corners, smooth mossy stone clearing in lower center. Cinematic depth with painterly soft distant forms and fine brushwork in foreground, exceptionally inviting, light and colorful, polished 3D animation environment concept art. IMPORTANT keep the middle 40 percent wide open with soft pale luminous mist and very few details so game characters can stand out when overlaid later. Full bleed, eye-level landscape perspective, no characters, no animals, no lettering, no signs, no UI, no logo, no border, no text anywhere.

## 新图标与蕉仓图集

内置 ImageGen 生成了 [游戏图标](../icon.png) 和 [蕉仓图集](warehouse_atlas.png)。蕉仓图集从左到右为竹编仓、加固仓和守园站，由独立仓库节点同时用于战斗与蕉园预览。

**图标提示词**

Square 1:1 full-bleed mobile app icon for an ORIGINAL friendly Chinese forest tower defense game, designed to read at 48 px. Strong single centered friendly baby monkey scout face and upper chest, a rich cocoa fur, cream muzzle and eyebrows, wide dark clear eyes, simple leaf-green bamboo headband with a single clean leaf shape and small golden bunch of bananas held near its cheek. Main face fills 64 percent of interior. The background is a simple rich deep jade circular gradient with subtle light and a very small amount of bamboo leaf silhouette near the edges. Tasteful stylized game art, grounded hand-painted 3D clay quality, soft dimensional highlights, clean readable outline, limited forest green and honey gold palette. Full bleed square with sufficient safe inset for a rounded OS mask; no added rounded border, no lettering or labels, no UI, no logo of an existing franchise. Cheerful, premium, readable.

**蕉仓提示词**

Create one sprite atlas of three original banana warehouses for a polished miniature 2.5D Chinese bamboo forest tower defense game. Landscape canvas, exactly three equal vertical columns, centers at 16.7, 50 and 83.3 percent of width, each wholly separate with generous transparent margins; all three front doors sit on one common baseline and roofs have no overlaps. View from the same moderately overhead orthographic game camera looking toward the front of each building. Left: a low honey-colored woven-bamboo fruit shed with tied bamboo posts and weathered pale green shingled curved roof, a few bananas just inside an open doorway. Middle: a sturdier honey-brown timber building on a stone sill with compact ochre curved tiled roof, defined dark reinforced rails, several ripe bananas in the central doorway. Right: an advanced frontier fruit depot with dark teal glazed layered roof and golden ridge, wrapped timber pillars on a stone foundation, compact attached front storage crates near the entrance, a rich bunch of ripe bananas at the central door. All are modest small game buildings with the same frontal orientation and believable roof thickness. Hand-painted stylized 3D miniature, tactile wood grain, sharp at small scale, warm sunlight and ambient shadows, no black cartoon outline. Each separate sprite must have genuine transparent alpha around its silhouette, no illustrated scene/background, no paper texture, no text, no characters, no outside shadow, no grass platform.

`ground_atlas.png` 和 `scenery_atlas.png` 由内置 ImageGen 生成。地表图集从左到右、从上到下对应第 1 至第 6 关。场景图集的六个区域由 `landscape_dressing.gd` 按原地形坐标绘制。场景图集保留透明通道。

## 高清底图

六关改用 [独立地表原画与提示词](gardens/README.md)。`landscape_painter.gd` 按关卡加载 `gardens/garden_1.png` 至 `garden_6.png`，`terrain.gdshader` 根据实际路线绘制土路、石道和水岸。旧地表图集保留作历史素材。

`maps/level_1.webp` 到 `maps/level_6.webp` 是 1936 × 1072 的关卡底图。场景、道路和水岸烘焙为一张带 Mipmap 的纹理，战役预览和每日守园共用。方格、3D 角色、投射物和效果仍在战斗中实时绘制。

路径终点的蕉仓由 [独立场景](../../scenes/warehouse.tscn) 在运行时挂载。底图烘焙只保留静态地表和地标。

修改路线、地表着色器或静态景物后，在仓库根目录用 Godot 图形版再次烘焙。首次制作时先在编辑器导入源图集，烘焙后再次导入底图。

```powershell
& $godot --path game --script (Resolve-Path 'tools/landscape/bake.gd')
& $godot --headless --path game --import
```

## 地标图集提示词

`landmark_atlas.png` 由内置 ImageGen 生成。六个区域从左到右、从上到下对应六关。图集入库时收敛了背景的半透明晕边，保留对象的透明边缘。

Produce ONE transparent PNG sprite atlas for use as real art in an original 2.5D monkey tower-defense game. Landscape 3:2, strictly 3 equal columns and 2 equal rows with each prop centered and 12% transparent padding on every side. Six completely disconnected isolated vegetation/landscape landmarks, transparent around them, no tile background or borders. Upper left: low warm bamboo pavilion with a rust brown shingled roof and little red tassels, a small cluster of bamboo at its feet. Upper middle: stack of smooth gray river stones beside blue iris blossoms and arching green reeds. Upper right: an old moss-covered angular standing stone arch with muted ochre shrubs and exposed rocks at its base. Lower left: rustic dark-wood lookout deck with timber bannister on a small cluster of weathered terracotta cliff rocks and ferns. Lower middle: pale weeping branch of a small willow, lavender flowers and gray-white stones together. Lower right: tiny dark wooden peaked roof shrine with a prominent warm golden paper lantern hanging from one side, umber rocks and dark evergreen shrub at the base. Slight overhead orthographic camera about 55 degrees looking down so roof shapes are visible, no oblique isometric twist, consistent top-left light. Original hand-painted, professionally art directed animated forest game, clean readable silhouettes, deliberate large value shapes, crisp edges with small brush texture, moderately saturated and grounded, no outlines, no typography, no characters, no bright illustration background, no large drop shadows outside props. Every landmark must fit its own cell. Exceptional production delivery at in-game size 100 pixels.

## 地表图集提示词

Use case: stylized-concept. Create ONE raster material swatch atlas for a polished Chinese bamboo forest tower defense game. Strict 3 columns by 2 rows equal regular rectangular cells filling the full image, no margin or borders and absolutely no lettering. Landscape 3:2 aspect ratio. Each cell is a different orthographic top-down clean ground albedo, very finely detailed hand-painted game terrain surface only, softly layered with tiny blades, moss, subtle leaf litter, fern tips and mottled earth, even exposure and no large objects. Cell order: top-left golden yellow-green park grass with a few fine bamboo leaves; top-middle bright jade green damp streamside grass with tiny speckles; top-right muted olive grass mixed with moss and a very fine gravel layer; bottom-left rich deep jade ravine grass with darker flecks; bottom-middle desaturated cool pale sage, moist fern grass and grey-green moss; bottom-right dusky blue spruce tinted moonlit grass with cool purple leaf litter. No paths, no water, no terrain rocks larger than tiny pebbles, no scenery, no shadows from objects, no trees, no characters, no structures, no text, no border, no gaps. Use exactly the full-bleed equal 3 by 2 grid with clean straight boundaries between all six swatches. Each swatch is a detailed material sample for repeated blending, devoid of focal features, photographed from directly above with depth texture and stylized hand-painted pigment.

## 场景图集提示词

Use case: stylized-concept. Create ONE genuinely transparent PNG sprite sheet for an original polished Chinese bamboo grove tower defense game. Exactly 3 evenly spaced columns and 2 evenly spaced rows, six independent isolated props centered in their own equal square cells, generous transparent padding and no overlap. No divider lines or labels. Each prop viewed from the same slightly tilted, nearly overhead orthographic game camera, flattering soft overhead light from upper left, hand-painted miniatures with rich material texture, each with a strong readable silhouette at 90px. Positions: top-left an asymmetric compact clump of golden green bamboo with 5 visible pale bamboo stems, yellow leaves and small ferns at base; top-center an asymmetric compact clump of deep emerald and jade bamboo with 5 visible bamboo stems, fern accents; top-right a clump of dusky blue-green bamboo with tiny pale mint leaf tips, 5 visible stems, moonlit cool lighting. Bottom-left a low asymmetric cluster of 4 rounded layered weathered slate boulders clad in olive moss and ferns, visible textured faceted faces; bottom-center a miniature Chinese forest passage, open wooden bamboo gate with small weathered teal tiled canopy and olive bamboo poles wrapped in rope, two small warm amber lanterns, open pass-through visible; bottom-right a richly crafted banana storage hut, warm ochre bamboo and timber, terracotta curved roof ridges, deep blue-green framed doorway with small visible bunch of bananas inside, stone foundation. No characters, no text, no opaque background, no platform, no terrain under any prop, no diffuse outer shadows, each object intact with clear isolation. A top-tier animated game miniature finish with warm wood and varied surface pigment, painterly PBR aesthetic.
