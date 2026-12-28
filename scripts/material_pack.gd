extends RefCounted

# Decode only the current biome. The raw texture pack is local to the APK.
static func texture(key:String,limit:int) -> Texture2D:
	var path:="res://assets/hd/"+key+".bank"
	if not FileAccess.file_exists(path):return null
	var im:=Image.new()
	if im.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:return null
	if im.get_width()>limit:
		im.resize(limit,roundi(im.get_height()*float(limit)/im.get_width()),Image.INTERPOLATE_BILINEAR)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

static func terrain(mat:ShaderMaterial,seed_id:int,mode:int) -> void:
	var pair: int=[0,2,4,6,8,10,2,8,10,4][[43,105,83,222,151,336,613,714,815,923].find(seed_id)]
	if not FileAccess.file_exists("res://assets/hd/0_Diffuse.bank"):return
	for i in range(2):
		for map in ["Diffuse","nor_gl","arm"]:
			var tex:=texture(str(pair+i)+"_"+map,([1024,2048,4096] if map=="Diffuse" else [512,1024,2048])[mode])
			if tex==null:return
			mat.set_shader_parameter(("bank_" if i==0 else "field_")+map,tex)
	mat.set_shader_parameter("hd",true)
