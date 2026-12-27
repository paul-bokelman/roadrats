class_name GraphicsTuning
extends Resource
## What the graphics levels mean: one value for Low, Medium and High each (graphics_tuning.tres), and setting them.
## What each costs: tools/perf.sh <level id> --costs --only=graphics

const FULL_SIZE_FROM := 0.84             ## closer than this to the real size, drawing smaller blurs more than it saves

@export var picture_height: Array[float]                          ## of the 3D picture; the interface is always sharp
@export var fxaa: Array[bool]                                     ## smooth edges, cheaply (not in Compatibility)
@export var msaa: Array[Viewport.MSAA]                            ## smooth edges, well
@export var lamp_shadow_size: Array[int]                          ## 0: lamps cast none
@export var sun_shadow_size: Array[int]
@export var sun_shadow_pieces: Array[DirectionalLight3D.ShadowMode]   ## each piece draws the scene again
@export var sun_shadow_reach: Array[float]                        ## metres; beyond, nothing casts one
@export var shadow_softness: Array[RenderingServer.ShadowQuality]
@export var contact_shade: Array[bool]                            ## SSAO: the soft dark where things meet
@export var contact_shade_quality: Array[RenderingServer.EnvironmentSSAOQuality]
@export var shadow_blur: Array[float]                             ## of the sun's
@export var bloom: Array[bool]                                    ## lamps and the sun glow a little


## Everything but the sun and the air (apply_air). height: of what `view` is shown in.
func apply(level: int, view: Viewport, height: float) -> void:
	var scale := clampf(picture_height[level] / maxf(height, 1.0), 0.0, 1.0)
	var sharpened := scale <= FULL_SIZE_FROM and RenderingServer.get_current_rendering_method() == "forward_plus"
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if sharpened else Viewport.SCALING_3D_MODE_BILINEAR   # (only Forward+ can)
	view.scaling_3d_scale = 1.0 if scale > FULL_SIZE_FROM else scale
	view.msaa_3d = msaa[level]
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if fxaa[level] else Viewport.SCREEN_SPACE_AA_DISABLED
	view.positional_shadow_atlas_size = lamp_shadow_size[level]
	RenderingServer.directional_shadow_atlas_set_size(sun_shadow_size[level], true)
	RenderingServer.positional_soft_shadow_filter_set_quality(shadow_softness[level])
	RenderingServer.directional_soft_shadow_filter_set_quality(shadow_softness[level])


## The part that belongs to a place's sun and air (look/desert_air.gd).
func apply_air(level: int, air: Environment, sun: DirectionalLight3D) -> void:
	air.ssao_enabled = contact_shade[level]
	RenderingServer.environment_set_ssao_quality(contact_shade_quality[level], level < 2, 0.5, 4, 40.0, 120.0)
	air.glow_enabled = bloom[level]
	sun.directional_shadow_mode = sun_shadow_pieces[level]
	sun.shadow_blur = shadow_blur[level]
	sun.directional_shadow_max_distance = sun_shadow_reach[level]
