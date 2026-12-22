# Púlpito limpo — teste visual

Ferramenta: image_gen integrada. Referências: sprite original e duas capturas fornecidas pelo usuário.

## Redesenho

Use case: style-transfer
Asset type: production pixel-art game tower sprite, redesigned LEVEL ONE religious ranged tower (wooden pulpit).
Input images: Image 1 is the actual current tower sprite to redesign; Image 2 is its enlarged in-game view; Image 3 is the USER'S DESIRED STYLE REFERENCE, a simple Craftpix wooden coffin and hooded character.
Primary request: redraw the tower as clean, deliberate, low-resolution pixel art with the same readable pixel clusters and restrained shading as reference 3. The original has cluttered noisy wood, muddy stairs and too many scattered highlights. Simplify it substantially.
Subject: one small blue-and-ivory robed priest wearing a white pointed bishop hat with muted gold trim, standing behind a wooden pulpit, an open cream book on its front ledge. Dark brown upright wooden backboard behind him, with a simple chamfered top. Compact wood-paneled raised pulpit with a clearly readable flat front and a narrower shaded side. A short flight of chunky clearly separated gray stone steps on the viewer's right. A small gray stone footing. Two tiny candle stands at lower left and right. Preserve the overall concept, scale and three-quarter overhead RPG perspective of the original.
Style: TRUE low-resolution pixel sprite, designed on a 50 by 50 pixel grid, enlarged exactly 20 times by nearest neighbor to 1000 by 1000 for delivery if native 50x50 output is not possible. Every pixel must snap to this uniform coarse grid. About 20 restrained opaque colors total. Contours in dark brown and dark slate, 1 logical pixel thick. Large flat uninterrupted wooden color areas, only 2 to 3 shades per material. Left lighting. Tiny simple human face, clear silhouette. Match reference 3's intentional blocky geometry and uncluttered surfaces.
Composition: one sprite only, entire tower visible, feet at bottom, centered, roughly 44 logical pixels wide and 47 logical pixels high within the 50x50 grid. Transparent background with real alpha. No ground scenery. No labels or text.
Avoid: high resolution illustration, painting, gradients, antialiasing, blur, microtexture, woodgrain noise, dither, realistic materials, ornamental filigree, photorealism, dramatic glow, extra objects, redesigning into a cathedral, changing the character species.

## Folha final de poses

Use case: precise-object-edit.
Asset type: 2D game sprite sheet. Use the attached redesigned religious pulpit as the design reference.
Produce a SINGLE SPRITE SHEET with EXACTLY THREE frames arranged horizontally, one row, three equal square cells. All three show the SAME small wooden pulpit tower, pixel for pixel identical architecture and camera. The tower body, base, stairs, book, backboard and candles must remain at exactly the SAME position and SAME scale in every cell.
Frame 1 LEFT: priest at rest behind the open book, one hand resting by the book.
Frame 2 CENTER: priest preparing a blessing, one hand raised near his chest.
Frame 3 RIGHT: priest extending his hand forward in a blessing, open book pages change from cream to pale yellow. No particle effects, no glow beyond contours.
Each cell is logically 50x50 native pixels. Design chunky true pixel art for that tiny resolution, uniformly enlarged. Tower occupies about 40px wide by 46px tall per cell. Keep the same simplification as reference: brown flat wooden panels, very simple gray steps on right, gray footing, two tiny candles, blue-and-cream bishop. The backboard should be simple flat dark brown, with ONE medium brown border. No grain, no gradients, no dither, only flat limited colors. Clear dark contours.
Background: ENTIRE background must be a perfectly uniform flat solid saturated MAGENTA #FF00FF chroma-key field. This is technical spritesheet output: absolutely NO CHECKERBOARD, no transparency preview grid, no texture, no shadows outside the objects, no decorative border, no text or numbers.
Layout: exactly three equally spaced complete towers, fixed baseline and center within equal square cells. All three entire silhouettes visible and separated by magenta empty space. Wide landscape 3:1 output.
