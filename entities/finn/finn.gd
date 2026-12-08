@tool
extends MeshInstance3D

enum BodyType { MALE, FEMALE }

const MALE_MESH := preload("res://assets/models/human/human_male.obj")
const FEMALE_MESH := preload("res://assets/models/human/human_female.obj")

@export var body: BodyType = BodyType.MALE:
	set(value):
		body = value
		mesh = FEMALE_MESH if body == BodyType.FEMALE else MALE_MESH
