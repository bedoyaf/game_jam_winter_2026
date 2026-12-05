# basement post-processing — full-screen shaders (sandbox)

**Owner:** martin. These are five `canvas_item` shaders that read the screen (`hint_screen_texture`). `scripts/basement/basement.gd` runs them in this order, each on a full-screen `ColorRect` with a `BackBufferCopy` before it, on a `CanvasLayer` under the dialog UI. Each pass has an on/off export and its own settings in the Inspector group **Post-processing**. All of them can be changed while the game runs. **P** in game switches all passes off and on.

1. `post_grade`: cold, muted grade. Desaturation, white balance, split toning, contrast, faded blacks.
2. `post_silhouette`: crushed blacks and foggy highlights, toward the town's style (dark silhouettes against light and fog, per `doc/design_jakub.md`).
3. `post_paint`: posterize with ordered dithering, plus ink outlines (Sobel edges on brightness).
4. `post_vignette`: vignette, blur toward the edges, glow around bright areas, colour fringing. Needs mipmaps on the screen texture, which may look plainer in the web build.
5. `post_grain`: film grain (stronger in darks, changing at film frame rate), flicker, scratches and dust.

To use a pass elsewhere, put a `ColorRect` (full rect, mouse filter Ignore) with a `ShaderMaterial` using the shader on a `CanvasLayer`. Put a `BackBufferCopy` (copy mode Viewport) before it if another pass comes earlier.
