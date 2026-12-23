"""Parametric conceptual CAD solids. mm. No manufacturing, pressure or electrical qualification."""
from pathlib import Path
import cadquery as cq
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from mpl_toolkits.mplot3d.art3d import Poly3DCollection
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'cad';FIG=ROOT/'figures';FIG.mkdir(exist_ok=True)
def box(x,y,z,at):
 return cq.Workplane('XY').box(x,y,z).translate(at)
def cyl(r,h,at):
 return cq.Workplane('XY').circle(r).extrude(h).translate(at)
parts={
 'base_tray':(box(900,430,30,(0,0,15)), '#8595a3'),
 'left_upright':(box(25,390,700,(-425,0,380)), '#b4c3cf'),
 'right_upright':(box(25,390,700,(425,0,380)), '#b4c3cf'),
 'rear_frame':(box(850,20,700,(0,195,380)), '#a1acb6'),
 'evaporator_proxy':(box(400,60,510,(-182,145,355)), '#3283af'),
 'fan_proxy':(cyl(155,35,(0,0,-17.5)).rotate((0,0,0),(1,0,0),90).translate((-182,45,355)), '#52677b'),
 'compressor_proxy':(cyl(90,250,(225,-75,30)), '#cc7b3b'),
 'condenser_proxy':(box(155,90,320,(235,112,210)), '#bc4e40'),
 'controller_enclosure':(box(200,88,125,(230,100,620)), '#367e67'),
 'hydronic_pump_proxy':(cyl(42,95,(115,-120,30)), '#25998b'),
 'buffer_tank_proxy':(cyl(120,490,(630,0,30)), '#60a4d3'),
 'buffer_foot':(box(280,280,30,(630,0,15)), '#8595a3'),
}
assembly=cq.Assembly(name='Concept_heat_pump_layout')
fig=plt.figure(figsize=(9,6));ax=fig.add_subplot(111,projection='3d')
for name,(shape,color) in parts.items():
 assert shape.val().isValid() and shape.val().Volume()>0
 cq.exporters.export(shape,str(OUT/(name+'.step')))
 cq.exporters.export(shape,str(OUT/(name+'.stl')))
 assembly.add(shape,name=name,color=cq.Color(color))
 vertices,triangles=shape.val().tessellate(.8)
 faces=[[vertices[i].toTuple() for i in tri] for tri in triangles]
 ax.add_collection3d(Poly3DCollection(faces,facecolor=color,edgecolor='none',alpha=.83 if name=='rear_frame' else .96))
assembly.save(str(OUT/'heat_pump_layout.step'))
ax.set(xlim=(-500,820),ylim=(-310,310),zlim=(0,760),xlabel='x (mm)',ylabel='y (mm)',zlabel='z (mm)')
ax.set_box_aspect((1320,620,760));ax.view_init(elev=22,azim=-72);ax.set_title('Concept appliance envelope and separate buffer proxy\nNo tubing, pressure boundary or manufacturing design')
fig.tight_layout();fig.savefig(FIG/'cad_layout.png',dpi=180);plt.close(fig)
# Re-import and check part geometry
for name,(shape,_) in parts.items():
 imported=cq.importers.importStep(str(OUT/(name+'.step')))
 assert imported.val().isValid()
 assert abs(imported.val().Volume()-shape.val().Volume())/shape.val().Volume()<1e-6
print('Validated STEP roundtrip for',len(parts),'conceptual solids')
