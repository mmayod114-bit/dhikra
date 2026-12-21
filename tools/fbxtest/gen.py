# minimal ASCII FBX 7.4 cube
v=[-1,-1,-1, 1,-1,-1, 1,1,-1, -1,1,-1, -1,-1,1, 1,-1,1, 1,1,1, -1,1,1]
idx=[0,3,2,-2, 4,5,6,-8, 0,1,5,-5, 1,2,6,-6, 2,3,7,-7, 3,0,4,-8]
open("cube.fbx","w").write(f"""; FBX 7.4.0 project file
FBXHeaderExtension:  {{
	FBXHeaderVersion: 1003
	FBXVersion: 7400
}}
GlobalSettings:  {{
	Version: 1000
	Properties70:  {{
		P: "UpAxis", "int", "Integer", "",1
		P: "UpAxisSign", "int", "Integer", "",1
		P: "FrontAxis", "int", "Integer", "",2
		P: "FrontAxisSign", "int", "Integer", "",1
		P: "CoordAxis", "int", "Integer", "",0
		P: "CoordAxisSign", "int", "Integer", "",1
		P: "UnitScaleFactor", "double", "Number", "",1
	}}
}}
Definitions:  {{
	Version: 100
	Count: 2
	ObjectType: "Model" {{
		Count: 1
	}}
	ObjectType: "Geometry" {{
		Count: 1
	}}
}}
Objects:  {{
	Geometry: 1000, "Geometry::Cube", "Mesh" {{
		Vertices: *{len(v)} {{
			a: {",".join(map(str,v))}
		}}
		PolygonVertexIndex: *{len(idx)} {{
			a: {",".join(map(str,idx))}
		}}
		GeometryVersion: 124
	}}
	Model: 2000, "Model::Cube", "Mesh" {{
		Version: 232
		Properties70:  {{
			P: "Lcl Translation", "Lcl Translation", "", "A",0,0,0
		}}
	}}
}}
Connections:  {{
	C: "OO",2000,0
	C: "OO",1000,2000
}}
""")
