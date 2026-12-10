extends Node3D

@export var nrOfImages : int
@export var camera : Camera3D
@export var object : Node3D
@export var objectMesh : MeshInstance3D
@export var subGuy : Node3D
@onready var sub_vp: SubViewport = $SubViewport
@onready var playerCamera : Camera3D = $SubViewport/OrbitRig/Camera3D
@onready var orbitRig = $SubViewport/OrbitRig

var distanceConstantValues = []
var boundingBoxHeights = []
var actualDistances = []
var cameraPositions = []

var basePosition
var rotationStep

var rng = RandomNumberGenerator.new()
var counter = 0
const path = "/home/exeboss/MinaFiler/GodotAutonomousCarTrainingImages/Empty/"
const txtPath = "/home/exeboss/MinaFiler/GodotAutonomousCarTrainingImages/Empty/Descriptions/"
var positions = {}
var currentClass = "empty"

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	print("Testing testing...")
	basePosition = object.position
	rotationStep = 2 * PI / nrOfImages
	playerCamera.current = true
	playerCamera.rotation.y = -PI

func CapturePNG(writePath: String) -> void:
	await RenderingServer.frame_post_draw  # make sure the frame is rendered
	var img: Image = sub_vp.get_texture().get_image()
	img.save_png(writePath)

func CaptureRawBytes() -> PackedByteArray:
	await RenderingServer.frame_post_draw
	var img: Image = sub_vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)  # known format for OpenCV
	return img.get_data()  # raw RGB bytes, ready for your Python socket
	
func SaveTXT(data):
	#file.store_line("filename,width,height,class,xmin,ymin,xmax,ymax")
	
	var camIndex = 0
	for fname in data:
		var file = FileAccess.open(txtPath + fname + ".txt", FileAccess.WRITE)
		
		var min_pos = data[fname][0]
		var max_pos = data[fname][1]
		var actual_xmin = min(min_pos.x, max_pos.x)
		var actual_xmax = max(min_pos.x, max_pos.x)
		var actual_ymin = min(min_pos.y, max_pos.y)
		var actual_ymax = max(min_pos.y, max_pos.y)
		var width = actual_xmax - actual_xmin
		var height = actual_ymax - actual_ymin
		var xCenter = (actual_xmin + actual_xmax) / 2
		var yCenter = (actual_ymin + actual_ymax) / 2
		
		var imgW = sub_vp.size.x
		var imgH = sub_vp.size.y
		
		#REMEMBER TO CHANGE THE INT FOR EACH CLASS!!!!
		#0 is red light etc
		#file.store_line("%d %.6f %.6f %.6f %.6f" % [4, xCenter / imgW, yCenter / imgH, width / imgW, height / imgH])
		file.store_line("%s" % [""])
		file.close()
		
		var actualDistance = (cameraPositions[camIndex] - object.global_position).length()
		camIndex += 1
		
		var k = height * actualDistance
		actualDistances.append(actualDistance)
		distanceConstantValues.append(k)
		boundingBoxHeights.append(height)
		
	#var file = FileAccess.open(txtPath + "distanceData" + ".csv", FileAccess.WRITE)
	#var avarage_k = 0
	#for constant in distanceConstantValues:
		#avarage_k += constant
	#avarage_k = avarage_k / len(distanceConstantValues)
	#file.store_line("%s, %.4f" % ["Avarage k: ", avarage_k])
	#
	#for i in range (0, nrOfImages):
		#file.store_line("%d, %d" % [actualDistances[i], avarage_k / boundingBoxHeights[i]])
	#file.close()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if counter < nrOfImages:
		var randomX = rng.randf_range(basePosition.x + 5, basePosition.x + 16)
		var randomY = rng.randf_range(13, 20)
		var randomZ = rng.randf_range(basePosition.z - 16, basePosition.z - 65)
		playerCamera.position = Vector3(randomX, randomY, randomZ)
		object.rotation.y += rotationStep
		orbitRig.rotation.y = object.rotation.y
		subGuy.rotation.y += 0.54
		
		var minimum = Vector3(INF, INF, INF)
		var maximum = Vector3(-INF, -INF, -INF)
		
		var aabb = objectMesh.get_aabb()  # MeshInstance3D local AABB
		var c = aabb.get_center()
		var hx = aabb.size.x / 2
		var hy = aabb.size.y / 2
		var hz = aabb.size.z / 2

		var ublc = c + Vector3(-hx,  hy,  hz)
		var ubrc = c + Vector3( hx,  hy,  hz)
		var uflc = c + Vector3(-hx,  hy, -hz)
		var ufrc = c + Vector3( hx,  hy, -hz)
		var lblc = c + Vector3(-hx, -hy,  hz)
		var lbrc = c + Vector3( hx, -hy,  hz)
		var lflc = c + Vector3(-hx, -hy, -hz)
		var lfrc = c + Vector3( hx, -hy, -hz)

		var corners = [ublc, ubrc, uflc, ufrc, lblc, lbrc, lflc, lfrc]
		
		for corner in corners:
			if corner.x > maximum.x:
				maximum.x = corner.x
			elif corner.x < minimum.x:
				minimum.x = corner.x
				
			if corner.y > maximum.y:
				maximum.y = corner.y
			elif corner.y < minimum.y:
				minimum.y = corner.y
				
			if corner.z > maximum.z:
				maximum.z = corner.z
			elif corner.z < minimum.z:
				minimum.z = corner.z
		
		
		var imageName = currentClass + str(counter)
		await CapturePNG(path + imageName + ".png")
		var min_pos_2d = playerCamera.unproject_position(objectMesh.to_global(minimum))
		var max_pos_2d = playerCamera.unproject_position(objectMesh.to_global(maximum))
		positions[imageName] = [min_pos_2d, max_pos_2d]
		counter += 1
		
		cameraPositions.append(playerCamera.global_position)
		
	if counter == nrOfImages:
		SaveTXT(positions)
		counter += 1
		
		
	
