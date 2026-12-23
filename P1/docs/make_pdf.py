import re,html
from pathlib import Path
from reportlab.platypus import SimpleDocTemplate,Paragraph,Spacer,PageBreak,Table,TableStyle,Image,Preformatted,KeepTogether
from reportlab.lib.styles import getSampleStyleSheet,ParagraphStyle
from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
root=Path(__file__).parent
for n,fn in [('DV','DejaVuSans.ttf'),('DVB','DejaVuSans-Bold.ttf'),('DVI','DejaVuSans-Oblique.ttf')]:
 pdfmetrics.registerFont(TTFont(n,'/usr/share/fonts/truetype/dejavu/'+fn))
pdfmetrics.registerFontFamily('DV',normal='DV',bold='DVB',italic='DVI',boldItalic='DVB')
styles={
 'body':ParagraphStyle('body',fontName='DV',fontSize=9.4,leading=14,textColor='#263849',spaceAfter=7),
 'h1':ParagraphStyle('h1',fontName='DVB',fontSize=17,leading=22,textColor='#134361',spaceBefore=15,spaceAfter=8,keepWithNext=True),
 'h2':ParagraphStyle('h2',fontName='DVB',fontSize=12,leading=16,textColor='#087c78',spaceBefore=10,spaceAfter=6,keepWithNext=True),
 'cap':ParagraphStyle('cap',fontName='DV',fontSize=8,leading=11,textColor='#536575',spaceAfter=9),
 'td':ParagraphStyle('td',fontName='DV',fontSize=8,leading=10.6,textColor='#263849'),
 'th':ParagraphStyle('th',fontName='DVB',fontSize=8,leading=11,textColor=colors.white),
 'code':ParagraphStyle('code',fontName='Courier',fontSize=8.2,leading=11,backColor='#edf4f5',spaceBefore=6,spaceAfter=7),
 'title':ParagraphStyle('title',fontName='DVB',fontSize=32,leading=37,textColor='#123955',spaceAfter=15),
 'sub':ParagraphStyle('sub',fontName='DV',fontSize=15,leading=22,textColor='#425870',spaceAfter=20)}
story=[Spacer(1,80),Paragraph('HeatPumpTestBench-SL',styles['title']),Paragraph('Model-based development, functional verification and experimental research for residential heat pump appliances',styles['sub']),Paragraph('Prepared for Abhijith Sivaprasadan | Independent engineering portfolio',styles['body']),Paragraph('22 December 2026  |  Starter package v0.1',styles['body']),Spacer(1,16),Paragraph('<b>STATUS:</b> Python reference executed. MATLAB and Simulink execution, full physical models and physical validation remain outstanding.',styles['body']),Spacer(1,14)]
img=Image(str(root.parent/'figures/cad_layout.png'));img._restrictSize(460,300);story.append(img);story.append(PageBreak())
src=(root/'Research_Plan.md').read_text().split('---',2)[2].strip().splitlines()
def inline(s):
 s=html.escape(s)
 s=re.sub(r'\*\*(.+?)\*\*',r'<b>\1</b>',s)
 s=re.sub(r'\[([^\]]+)\]\((https?://[^)]+)\)',r'<link href="\2" color="#086c80">\1</link>',s)
 s=re.sub(r'`([^`]+)`',r'<font color="#087c78">\1</font>',s)
 s=re.sub(r'\$([^$]+)\$',lambda m:html.escape(m.group(1).replace('\\dot ','').replace('\\theta','theta').replace('\\Delta','delta').replace('\\rho','rho').replace('\\eta','eta').replace('\\frac','fraction').replace('{','').replace('}','')),s)
 return s
headings=[v[2:] for v in src if v.startswith('# ')]
story.append(Paragraph('Contents',styles['h1']))
for i,h in enumerate(headings,1):story.append(Paragraph(f'{i:02d}  {inline(h)}',styles['body']))
story.append(PageBreak())
i=0;eq=0
while i<len(src):
 l=src[i].strip()
 if not l:i+=1;continue
 if l.startswith('## '):story.append(Paragraph(inline(l[3:]),styles['h2']))
 elif l.startswith('# '):story.append(Paragraph(inline(l[2:]),styles['h1']))
 elif l.startswith('!['):
  m=re.search(r'!\[(.*?)\]\((.*?)\)',l)
  img=Image(str(root/m.group(2)));img._restrictSize(465,300);story.append(KeepTogether([img,Paragraph(inline(m.group(1)),styles['cap'])]))
 elif l.startswith('|'):
  rows=[]
  while i<len(src) and src[i].strip().startswith('|'):
   rr=[x.strip() for x in src[i].strip().strip('|').split('|')]
   if not all(re.fullmatch(r'[:\- ]+',x) for x in rr):rows.append(rr)
   i+=1
  if rows:
   n=len(rows[0]); width=487
   a=[[Paragraph(inline(x),styles['th' if j==0 else 'td']) for x in r] for j,r in enumerate(rows)]
   widths=[width/n]*n if n!=2 else [width*.38,width*.62]
   t=Table(a,colWidths=widths,repeatRows=1,hAlign='LEFT');t.setStyle(TableStyle([('BACKGROUND',(0,0),(-1,0),colors.HexColor('#143c57')),('ROWBACKGROUNDS',(0,1),(-1,-1),[colors.white,colors.HexColor('#f0f5f7')]),('VALIGN',(0,0),(-1,-1),'TOP'),('LEFTPADDING',(0,0),(-1,-1),6),('RIGHTPADDING',(0,0),(-1,-1),6),('TOPPADDING',(0,0),(-1,-1),5),('BOTTOMPADDING',(0,0),(-1,-1),5)]));story.extend([t,Spacer(1,8)])
  continue
 elif l.startswith('$$'):
  eq+=1; formula=l.strip('$')
  try:
   fig=plt.figure(figsize=(7.1,.55));fig.text(.5,.5,'$'+formula+'$',ha='center',va='center',fontsize=12);out=root.parent/'figures'/f'equation_{eq}.png';fig.savefig(out,dpi=180,bbox_inches='tight',pad_inches=.05);plt.close(fig);img=Image(str(out));img._restrictSize(460,55);story.append(img);story.append(Spacer(1,5))
  except Exception:
   plt.close('all');story.append(Paragraph(inline(formula),styles['body']))
 elif l.startswith('```'):
  buf=[];i+=1
  while i<len(src) and not src[i].startswith('```'):buf.append(src[i]);i+=1
  story.append(Preformatted('\n'.join(buf),styles['code']))
 else:story.append(Paragraph(inline(l),styles['body']))
 i+=1
def footer(c,d):
 c.saveState();c.setStrokeColor(colors.HexColor('#dce5eb'));c.line(54,810,541,810);c.setFont('DV',7.5);c.setFillColor(colors.HexColor('#667085'));c.drawString(54,815,'HEATPUMPTESTBENCH-SL | RESEARCH PLAN | v0.1');c.drawRightString(541,31,f'{d.page}');c.restoreState()
doc=SimpleDocTemplate(str(root/'Research_Plan.pdf'),pagesize=A4,leftMargin=54,rightMargin=54,topMargin=49,bottomMargin=50,title='HeatPumpTestBench-SL Research Plan',author='Prepared for Abhijith Sivaprasadan')
doc.build(story,onFirstPage=footer,onLaterPages=footer)
