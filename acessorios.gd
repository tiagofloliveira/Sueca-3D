extends RefCounted

# Indices 0..2 are also used by existing preference files and room codes.
const NAMES=["Café","Pastel de nata","Cigarro","Tremoços","Fino"]
const EDIBLE=[0,1,3,4]
const FULL=[2,2,0,4,3]
const DEFAULTS=[3,20,9,6]

static func valid(mask:int):
	if mask<0 or mask>=1<<NAMES.size(): return false
	var count=0
	for k in NAMES.size():
		if mask & (1<<k): count+=1
	return count<=2

static func stock(mask:int):
	var amounts=FULL.duplicate()
	for k in EDIBLE:
		if not mask & (1<<k): amounts[k]=0
	return amounts

# From the local camera, seats run from the viewer to the right, across and left.
# Each pair is on the seated player's left, clear of the exposed trump.
const SPOTS=[
	[Vector3(-1.013,.004,.112),Vector3(-.944,.004,.434)],
	[Vector3(1.009,.004,.263),Vector3(.898,.004,.56)],
	[Vector3(.337,.004,-.965),Vector3(.652,.004,-.786)],
	[Vector3(-.579,.004,-.842),Vector3(-.846,.004,-.557)]
]

static func spot(id:int,mask:int,k:int):
	# Tall glasses go behind the other item. Reserve the near slot for the ashtray.
	var slot=0
	for other in [4,0,3,1,2]:
		if other==k: break
		if mask & (1<<other): slot=1
	return SPOTS[id][slot]
