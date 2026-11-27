@tool
extends EditorPlugin

const OUTPUT_DIR := "C:/Users/OrlandoMyl/Videos/"
const EXTENSION := ".avi"

func _enter_tree() -> void:
	if EditorInterface.is_movie_maker_enabled():
		_atualizar_caminho_video()

func _build() -> bool:
	# Só atualiza o nome e cria a pasta se o botão Movie Maker estiver ativado no editor
	if EditorInterface.is_movie_maker_enabled():
		_atualizar_caminho_video()
	return true

func _atualizar_caminho_video() -> void:
	if not DirAccess.dir_exists_absolute(OUTPUT_DIR):
		DirAccess.make_dir_recursive_absolute(OUTPUT_DIR)
	
	var dt := Time.get_datetime_dict_from_system()
	var timestamp := "%04d-%02d-%02d_%02d-%02d-%02d" % [dt.year, dt.month, dt.day, dt.hour, dt.minute, dt.second]
	var novo_caminho := OUTPUT_DIR + "video_" + timestamp + EXTENSION
	
	ProjectSettings.set_setting("editor/movie_writer/movie_file", novo_caminho)
	ProjectSettings.save()
