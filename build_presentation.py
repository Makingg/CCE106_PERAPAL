from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
from xml.sax.saxutils import escape
from datetime import datetime, timezone

OUT = Path(__file__).with_name('PeraPal_Project_Presentation.pptx')
TMP = Path(__file__).with_name('.pptx_package')
EMU = 914400
W, H = 13.333333, 7.5
NAVY = '0B1220'
PANEL = '151F30'
PANEL2 = '1C2B3D'
TEAL = '20D6C2'
WHITE = 'F5F7FA'
MUTED = 'AAB7C5'
INK = '10202D'
LIGHT = 'F4F7F8'
GREEN = '47D7A5'

def emu(v): return str(round(v * EMU))
def xml_color(color): return f'<a:solidFill><a:srgbClr val="{color}"/></a:solidFill>'

class Slide:
    def __init__(self, bg=NAVY):
        self.bg, self.shapes, self.id = bg, [], 2

    def shape(self, x, y, w, h, fill=None, radius=False, line=None, line_width=1):
        sid = self.id; self.id += 1
        geom = 'roundRect' if radius else 'rect'
        fill_xml = xml_color(fill) if fill else '<a:noFill/>'
        line_xml = (f'<a:ln w="{int(line_width*12700)}">{xml_color(line)}'
                    '</a:ln>') if line else '<a:ln><a:noFill/></a:ln>'
        self.shapes.append(f'''<p:sp><p:nvSpPr><p:cNvPr id="{sid}" name="Shape {sid}"/><p:cNvSpPr/><p:nvPr/></p:nvSpPr><p:spPr><a:xfrm><a:off x="{emu(x)}" y="{emu(y)}"/><a:ext cx="{emu(w)}" cy="{emu(h)}"/></a:xfrm><a:prstGeom prst="{geom}"><a:avLst/></a:prstGeom>{fill_xml}{line_xml}</p:spPr></p:sp>''')

    def text(self, x, y, w, h, value, size=16, color=WHITE, bold=False,
             align='l', valign='ctr', font='Aptos', margin=0.02, italic=False):
        sid = self.id; self.id += 1
        paras = []
        for line in str(value).split('\n'):
            paras.append(f'''<a:p><a:pPr algn="{align}"/><a:r><a:rPr lang="en-US" sz="{int(size*100)}" b="{1 if bold else 0}" i="{1 if italic else 0}">{xml_color(color)}<a:latin typeface="{font}"/></a:rPr><a:t xml:space="preserve">{escape(line)}</a:t></a:r><a:endParaRPr lang="en-US" sz="{int(size*100)}"/></a:p>''')
        body = f'<p:txBody><a:bodyPr wrap="square" anchor="{valign}" lIns="{emu(margin)}" rIns="{emu(margin)}" tIns="{emu(margin)}" bIns="{emu(margin)}"/><a:lstStyle/>{"".join(paras)}</p:txBody>'
        self.shapes.append(f'''<p:sp><p:nvSpPr><p:cNvPr id="{sid}" name="Text {sid}"/><p:cNvSpPr txBox="1"/><p:nvPr/></p:nvSpPr><p:spPr><a:xfrm><a:off x="{emu(x)}" y="{emu(y)}"/><a:ext cx="{emu(w)}" cy="{emu(h)}"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom><a:noFill/><a:ln><a:noFill/></a:ln></p:spPr>{body}</p:sp>''')

    def line(self, x1, y1, x2, y2, color=TEAL, width=2):
        sid = self.id; self.id += 1
        x, y = min(x1,x2), min(y1,y2)
        w, h = abs(x2-x1) or 0.001, abs(y2-y1) or 0.001
        flip = ' flipV="1"' if (x2-x1)*(y2-y1) < 0 else ''
        self.shapes.append(f'''<p:sp><p:nvSpPr><p:cNvPr id="{sid}" name="Line {sid}"/><p:cNvSpPr/><p:nvPr/></p:nvSpPr><p:spPr><a:xfrm{flip}><a:off x="{emu(x)}" y="{emu(y)}"/><a:ext cx="{emu(w)}" cy="{emu(h)}"/></a:xfrm><a:prstGeom prst="line"><a:avLst/></a:prstGeom><a:noFill/><a:ln w="{int(width*12700)}">{xml_color(color)}</a:ln></p:spPr></p:sp>''')

    def header(self, kicker, title, subtitle=None):
        self.text(.65,.34,11.9,.24,kicker.upper(),9,TEAL,True)
        self.text(.65,.72,12, .55,title,28,WHITE,True)
        if subtitle: self.text(.67,1.34,12,.35,subtitle,12,MUTED)

    def footer(self, n):
        self.line(.65,7.1,12.68,7.1,'2B3948',.8)
        self.text(.68,7.15,5,.18,'PERAPAL  •  PROJECT PRESENTATION',7,MUTED,True)
        self.text(12.1,7.14,.55,.2,f'{n:02}',8,TEAL,True,align='r')

    def phone(self, x, y, scale, screen='home'):
        # UI previews are vector recreations from the implemented Flutter screens.
        w,h=2.15*scale,4.5*scale
        self.shape(x,y,w,h,'05090E',True,line='3B4855',line_width=1)
        sx,sy=x+.09*scale,y+.12*scale; sw,sh=w-.18*scale,h-.24*scale
        self.shape(sx,sy,sw,sh,'F7F8FA',True)
        self.text(sx+.13*scale,sy+.12*scale,sw-.26*scale,.16*scale,'9:41  •  ●●●',6*scale,INK,True)
        title={'home':'PeraPal','history':'History','reports':'Reports','convert':'Convert'}.get(screen,'PeraPal')
        self.text(sx+.15*scale,sy+.38*scale,sw-.3*scale,.32*scale,title,13*scale,INK,True)
        cy=sy+.82*scale
        if screen=='home':
            self.shape(sx+.13*scale,cy,sw-.26*scale,.9*scale,'101820',True)
            self.text(sx+.25*scale,cy+.12*scale,sw-.5*scale,.2*scale,'TOTAL BALANCE',6*scale,'C6D0D7',True)
            self.text(sx+.25*scale,cy+.4*scale,sw-.5*scale,.3*scale,'PHP 24,580',14*scale,WHITE,True)
            self.text(sx+.14*scale,cy+1.06*scale,sw-.28*scale,.23*scale,'MY WALLETS',7*scale,INK,True)
            for i,(cur,name,amt) in enumerate([('PHP','Everyday','18,400'),('USD','Travel','110.00')]):
                yy=cy+1.35*scale+i*.73*scale
                self.shape(sx+.13*scale,yy,sw-.26*scale,.62*scale,'FFFFFF',True,line='DDE3E8')
                self.text(sx+.24*scale,yy+.08*scale,.42*scale,.18*scale,cur,7*scale,'168C84',True)
                self.text(sx+.24*scale,yy+.31*scale,.85*scale,.18*scale,name,8*scale,INK,True)
                self.text(sx+1.15*scale,yy+.25*scale,.68*scale,.2*scale,amt,8*scale,INK,True,align='r')
            self.shape(sx+.14*scale,cy+2.48*scale,sw-.28*scale,.4*scale,'E9F7F5',True)
            self.text(sx+.18*scale,cy+2.58*scale,sw-.36*scale,.2*scale,'＋ Cash In    − Cash Out',7*scale,'176C67',True,align='ctr')
        elif screen=='history':
            self.shape(sx+.13*scale,cy,sw-.26*scale,.4*scale,'FFFFFF',True,line='DDE3E8')
            self.text(sx+.22*scale,cy+.1*scale,sw-.44*scale,.18*scale,'Search transactions…',7*scale,'71808C')
            for i,(cat,date,amt) in enumerate([('Food','Today','− PHP 250'),('Allowance','Yesterday','+ PHP 3,000'),('School','Dec 10','− PHP 600'),('Bills','Dec 08','− PHP 1,200')]):
                yy=cy+.62*scale+i*.68*scale
                self.shape(sx+.12*scale,yy,sw-.24*scale,.57*scale,'FFFFFF',True,line='E2E7EB')
                self.text(sx+.22*scale,yy+.08*scale,1.05*scale,.18*scale,cat,8*scale,INK,True)
                self.text(sx+.22*scale,yy+.31*scale,.82*scale,.15*scale,date,6*scale,'7C8993')
                self.text(sx+1.12*scale,yy+.18*scale,.7*scale,.2*scale,amt,7*scale,'168C84' if '+' in amt else INK,True,align='r')
        elif screen=='reports':
            self.shape(sx+.13*scale,cy,sw-.26*scale,.36*scale,'FFFFFF',True,line='DDE3E8')
            self.text(sx+.22*scale,cy+.09*scale,sw-.44*scale,.18*scale,'Month    Dec 2026     ▾',7*scale,INK,True)
            self.text(sx+.14*scale,cy+.53*scale,sw-.28*scale,.18*scale,'Cash-out by category (PHP)',7*scale,INK,True)
            gx,gy=sx+.18*scale,cy+.84*scale
            self.line(gx,gy+.92*scale,gx+1.62*scale,gy+.92*scale,'C7D2DA',.6)
            for j,hh in enumerate([.36,.6,.82]):
                bx=gx+(.2+j*.48)*scale
                self.shape(bx,gy+(.92-hh)*scale,.22*scale,hh*scale,TEAL,True)
                self.text(bx-.08*scale,gy+.97*scale,.4*scale,.16*scale,['Food','School','Bills'][j],5.5*scale,'596875',False,align='ctr')
            self.text(sx+.14*scale,cy+2.13*scale,sw-.28*scale,.18*scale,'Currency trend',7*scale,INK,True)
            self.shape(sx+.13*scale,cy+2.42*scale,sw-.26*scale,.32*scale,'FFFFFF',True,line='DDE3E8')
            self.text(sx+.22*scale,cy+2.49*scale,sw-.44*scale,.16*scale,'USD → PHP     1M',7*scale,INK,True)
            pts=[(0,.45),(.32,.36),(.63,.55),(.92,.3),(1.22,.2),(1.55,.4)]
            for a,b in zip(pts,pts[1:]): self.line(gx+a[0]*scale,cy+2.9*scale+a[1]*scale,gx+b[0]*scale,cy+2.9*scale+b[1]*scale,'168C84',1.8)
        else:
            self.shape(sx+.13*scale,cy,sw-.26*scale,.75*scale,'FFFFFF',True,line='DDE3E8')
            self.text(sx+.22*scale,cy+.12*scale,sw-.44*scale,.17*scale,'FROM   PHP',7*scale,'65737E',True)
            self.text(sx+.22*scale,cy+.38*scale,sw-.44*scale,.26*scale,'10,000.00',13*scale,INK,True)
            self.text(sx+.82*scale,cy+.85*scale,.4*scale,.28*scale,'⇅',16*scale,'168C84',True,align='ctr')
            self.shape(sx+.13*scale,cy+1.25*scale,sw-.26*scale,.78*scale,'101820',True)
            self.text(sx+.22*scale,cy+1.37*scale,sw-.44*scale,.18*scale,'TO   USD',7*scale,'B7C3CC',True)
            self.text(sx+.22*scale,cy+1.68*scale,sw-.44*scale,.25*scale,'184.50',13*scale,WHITE,True)
            self.text(sx+.18*scale,cy+2.22*scale,sw-.36*scale,.3*scale,'1 PHP = 0.01845 USD',7*scale,INK,True,align='ctr')
            self.shape(sx+.15*scale,cy+2.7*scale,sw-.3*scale,.4*scale,'E8F7F5',True)
            self.text(sx+.2*scale,cy+2.8*scale,sw-.4*scale,.18*scale,'★ Save favorite pair',7*scale,'176C67',True,align='ctr')
        # Persistent tab bar shown in the implementation.
        navy=sy+sh-.42*scale
        self.line(sx+.1*scale,navy,sx+sw-.1*scale,navy,'E0E5E9',.6)
        self.text(sx+.1*scale,navy+.1*scale,sw-.2*scale,.2*scale,'⌂       ◷       ⇄       ▥',8*scale,'596873',True,align='ctr')

slides=[]

# 1 — title slide
s=Slide(); s.shape(8.45,0,4.88,7.5,PANEL)
s.text(.78,.58,4,.3,'STUDENT PROJECT  /  MOBILE FINANCE',10,TEAL,True)
s.text(.78,1.5,6.7,1.35,'PeraPal',42,WHITE,True)
s.text(.8,2.95,6.4,.8,'A multi-currency wallet and\npersonal finance companion',22,MUTED)
s.line(.8,4.15,2.1,4.15,TEAL,4)
s.text(.8,4.48,6.3,.72,'Track wallets. Record money movement.\nConvert currencies and review spending.',15,WHITE)
s.text(.8,5.62,6.3,.28,'PRESENTED BY  __________________________________',9,MUTED,True)
s.text(.8,6.55,6,.25,'FLUTTER  •  DART  •  FIREBASE',10,MUTED,True)
s.phone(9.22,.86,1.15,'home')
s.text(8.8,6.42,3.9,.3,'ONE PLACE FOR EVERY WALLET',9,TEAL,True,align='ctr')
slides.append(s)

# 2 — project intro
s=Slide(); s.header('01  /  Project introduction','Money across currencies gets hard to follow','PeraPal brings everyday wallet tracking and currency tools into one mobile app.')
s.shape(.7,2.05,5.45,3.95,PANEL,True)
s.text(1.05,2.35,4.8,.35,'THE PROBLEM',11,TEAL,True)
s.text(1.05,2.92,4.7,1.42,'Balances and spending can be scattered across cash, cards, and currencies.',24,WHITE,True)
s.text(1.05,4.75,4.65,.83,'Without a simple record, it is harder to see what came in, what went out, and how currencies compare.',13,MUTED)
s.shape(6.45,2.05,6.15,3.95,'123042',True)
s.text(6.82,2.35,5.25,.35,'PROJECT OBJECTIVES',11,TEAL,True)
for i,(num,copy) in enumerate([('01','Keep multiple currency wallets together'),('02','Record and review cash-in and cash-out'),('03','Make currency conversion easy to check')]):
    yy=3.0+i*.83
    s.shape(6.84,yy,.52,.52,TEAL,True)
    s.text(6.85,yy+.11,.5,.2,num,9,NAVY,True,align='ctr')
    s.text(7.58,yy+.02,4.5,.45,copy,15,WHITE,True)
s.footer(2); slides.append(s)

# 3 — audience and features
s=Slide(); s.header('02  /  Target users & features','Designed for people juggling more than one balance','A practical companion for students, travelers, and anyone tracking money in different currencies.')
cards=[('STUDENTS','Track allowances, daily cash-out, and school expenses.'),('TRAVELERS','Keep trip money in local and foreign currency wallets.'),('EVERYDAY USERS','See balances, activity, and exchange rates in one place.')]
for i,(title,desc) in enumerate(cards):
    x=.72+i*4.18
    s.shape(x,2.05,3.82,1.35,PANEL,True)
    s.text(x+.22,2.26,3.4,.23,title,10,TEAL,True)
    s.text(x+.22,2.64,3.35,.55,desc,11,WHITE)
s.text(.75,3.78,5,.28,'CORE FEATURES',10,MUTED,True)
features=[('Wallets','Multiple currencies, balances, details'),('Transactions','Cash-in, cash-out, transfers, history'),('Converter','Live rates, swap, favorite pairs'),('Reports','Category totals and rate trends'),('App lock','PIN, optional biometrics, timeout'),('Settings','Home currency, dark mode, CSV export')]
for i,(title,desc) in enumerate(features):
    col=i%3; row=i//3; x=.72+col*4.18; y=4.18+row*1.12
    s.shape(x,y,3.82,.9,PANEL2,True)
    s.text(x+.18,y+.12,3.45,.2,title,12,WHITE,True)
    s.text(x+.18,y+.43,3.45,.3,desc,9,MUTED)
s.footer(3); slides.append(s)

# 4 — UI designs
s=Slide(); s.header('03  /  UI design','A familiar four-tab mobile layout','Screen previews recreated from the implemented Flutter UI; example values are illustrative.')
for x,screen,label in [(1.1,'home','HOME  /  BALANCES'),(5.58,'history','HISTORY  /  ACTIVITY'),(10.05,'reports','REPORTS  /  INSIGHTS')]:
    s.phone(x,1.78,.92,screen)
    s.text(x-.12,6.12,2.4,.25,label,9,TEAL,True,align='ctr')
s.footer(4); slides.append(s)

# 5 — technology stack
s=Slide(); s.header('04  /  Technologies used','Flutter app, connected to Firebase and exchange-rate data','The code separates screens, state, models, and service integrations.')
stack=[('APP','Dart 3.14+\nFlutter / Material UI','Cross-platform mobile interface'),('STATE','Provider','App state and screen updates'),('DATA','Cloud Firestore','Wallets, transactions, rates, settings'),('RATES','Frankfurter API','Currency list, latest rates, history'),('DEVICE','Secure Storage\nLocal Auth','PIN hash and optional biometric unlock')]
for i,(title,tech,role) in enumerate(stack):
    x=.65+i*2.55
    s.shape(x,2.25,2.28,2.55,PANEL,True)
    s.text(x+.18,2.48,1.9,.24,title,10,TEAL,True)
    s.text(x+.18,2.95,1.92,.7,tech,15,WHITE,True)
    s.line(x+.18,3.84,x+2.05,3.84,'344556',1)
    s.text(x+.18,4.03,1.92,.53,role,10,MUTED)
s.text(.72,5.35,11.9,.35,'Key packages: cloud_firestore  •  provider  •  fl_chart  •  http  •  intl  •  local_auth  •  flutter_secure_storage',11,WHITE)
s.text(.72,5.88,11.9,.44,'Developer tools: Flutter SDK, Dart, Android/iOS project tooling, Firebase configuration.',10,MUTED)
s.footer(5); slides.append(s)

# 6 — application implementation
s=Slide(); s.header('05  /  Application implementation','From setup to a useful money overview','The app uses a short flow to move from secure setup into everyday wallet management.')
steps=[('01','SET UP','Choose home currency\nand create a 4-digit PIN'),('02','ADD WALLETS','Create wallet names\nand opening balances'),('03','RECORD ACTIVITY','Add cash-in, cash-out,\nor a same-currency transfer'),('04','REVIEW & CONVERT','See balances and history;\nconvert or inspect reports')]
for i,(num,title,desc) in enumerate(steps):
    x=.76+i*3.12
    s.shape(x,2.45,2.65,2.05,PANEL,True)
    s.shape(x+.18,2.66,.52,.52,TEAL,True)
    s.text(x+.19,2.78,.5,.18,num,9,NAVY,True,align='ctr')
    s.text(x+.18,3.36,2.25,.23,title,10,TEAL,True)
    s.text(x+.18,3.75,2.25,.58,desc,11,WHITE)
    if i<3:
        s.line(x+2.68,3.47,x+3.06,3.47,'466272',2)
s.shape(.78,5.12,11.75,.92,'123042',True)
s.text(1.02,5.36,11.25,.37,'Dashboard  →  Wallets  →  Transactions  →  History  /  Converter  /  Reports',14,WHITE,True,align='ctr')
s.text(.8,6.3,11.6,.25,'Balance effects are validated before save; transaction changes update the linked wallet records.',10,MUTED,align='ctr')
s.footer(6); slides.append(s)

# 7 — data and API integration
s=Slide(); s.header('06  /  Database & API integration','Firestore stores the app’s records; Frankfurter supplies rates','The rate service saves fetched results in Firestore for reuse and trend displays.')
s.shape(.75,2.05,5.55,3.85,PANEL,True)
s.text(1.08,2.35,4.8,.27,'CLOUD FIRESTORE',11,TEAL,True)
collections=[('wallets','Names, currency, balance, timestamps'),('transactions','Type, amount, category, wallet, date'),('rates','Latest rates, currency list, time series'),('favorite_pairs','Saved base / target selections'),('settings/app','Home currency preference')]
for i,(name,desc) in enumerate(collections):
    yy=2.9+i*.52
    s.shape(1.08,yy,1.7,.34,'243446',True)
    s.text(1.15,yy+.07,1.56,.16,name,8,TEAL,True)
    s.text(2.98,yy+.04,2.95,.24,desc,9,WHITE)
s.shape(6.65,2.05,5.93,3.85,'123042',True)
s.text(6.98,2.35,5.15,.27,'RATE LOOKUP FLOW',11,TEAL,True)
nodes=[('PeraPal','requests currency / pair'),('Frankfurter API','returns latest / historical rates'),('Firestore','caches list, pair, time series'),('Converter & Reports','show result and trend')]
for i,(title,desc) in enumerate(nodes):
    yy=2.88+i*.68
    s.shape(7.0,yy,1.95,.42,PANEL2,True)
    s.text(7.1,yy+.1,1.75,.18,title,9,WHITE,True,align='ctr')
    s.text(9.18,yy+.08,2.95,.27,desc,9,MUTED)
    if i<3: s.line(7.98,yy+.44,7.98,yy+.62,TEAL,1.5)
s.text(.83,6.2,11.7,.36,'The project initializes Firebase on launch and accesses Firestore through dedicated service classes.',10,MUTED)
s.footer(7); slides.append(s)

# 8 — testing and output
s=Slide(); s.header('07  /  Testing & results','Implemented screens produce a connected finance workflow','The repository includes a minimal widget test; wider functional test coverage remains future work.')
s.shape(.75,2.05,5.5,3.95,PANEL,True)
s.text(1.08,2.35,4.85,.27,'WHAT IS PRESENT IN THE REPOSITORY',10,TEAL,True)
checks=[('✓','Wallet and transaction forms with validation'),('✓','History, filters, edit/delete and CSV export'),('✓','Currency conversion and rate-trend charts'),('✓','PIN lock, biometric option, light/dark themes')]
for i,(mark,copy) in enumerate(checks):
    yy=2.98+i*.62
    s.text(1.08,yy,.3,.25,mark,13,GREEN,True)
    s.text(1.52,yy,4.25,.32,copy,11,WHITE)
s.shape(6.62,2.05,5.95,3.95,'123042',True)
s.text(6.98,2.35,5.2,.27,'TEST SCOPE & OBSERVED OUTPUT',10,TEAL,True)
s.text(6.98,2.95,5.0,.56,'Automated test found: one basic widget test.',15,WHITE,True)
s.text(6.98,3.65,5.05,.74,'It checks that the PeraPalApp type is available. It does not exercise full user flows or verify backend data.',11,MUTED)
s.line(6.98,4.65,12.1,4.65,'365065',1)
s.text(6.98,4.87,5.05,.67,'Observed UI outputs: PIN lock, wallet dashboard, transaction history, converter, and reports screens.',11,WHITE)
s.text(.85,6.32,11.7,.28,'No full automated integration or usability test results are included in the current project files.',9,MUTED,italic=True)
s.footer(8); slides.append(s)

# 9 — conclusion
s=Slide(); s.header('08  /  Conclusion','PeraPal makes multi-currency tracking easier to see','A single mobile app connects wallet balances, transaction records, live conversion, and spending reports.')
s.shape(.75,2.1,7.25,3.78,PANEL,True)
s.text(1.12,2.45,6.35,.3,'PROJECT TAKEAWAY',11,TEAL,True)
s.text(1.12,3.05,6.25,1.12,'One place to track money\nacross wallets and currencies.',25,WHITE,True)
s.text(1.12,4.6,6.25,.68,'Built with Flutter and Firebase, with a connected currency API and a PIN-protected app experience.',13,MUTED)
s.shape(8.45,2.1,4.12,3.78,'123042',True)
s.text(8.82,2.45,3.3,.3,'NEXT IMPROVEMENTS',10,TEAL,True)
for i,t in enumerate(['Per-user authentication & data rules','More automated tests','Clearer chart labels and accessibility','Offline and sync behavior review']):
    yy=3.02+i*.58
    s.shape(8.84,yy,.12,.12,TEAL,True)
    s.text(9.12,yy-.08,3.0,.33,t,10,WHITE)
s.text(.78,6.38,11.8,.3,'Thank you',16,TEAL,True,align='ctr')
s.footer(9); slides.append(s)

def slide_xml(slide):
    tree=''.join(slide.shapes)
    return f'''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<p:sld xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"><p:cSld><p:bg><p:bgPr>{xml_color(slide.bg)}<a:effectLst/></p:bgPr></p:bg><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr>{tree}</p:spTree></p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sld>'''

def write_package():
    import shutil
    if TMP.exists(): shutil.rmtree(TMP)
    (TMP/'ppt/slides/_rels').mkdir(parents=True)
    (TMP/'ppt/_rels').mkdir(parents=True)
    (TMP/'ppt/slideLayouts/_rels').mkdir(parents=True)
    (TMP/'ppt/slideMasters/_rels').mkdir(parents=True)
    (TMP/'ppt/theme').mkdir(parents=True)
    (TMP/'_rels').mkdir(parents=True)
    (TMP/'docProps').mkdir(parents=True)
    types=['<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>','<Default Extension="xml" ContentType="application/xml"/>','<Override PartName="/ppt/presentation.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.presentation.main+xml"/>','<Override PartName="/ppt/slideMasters/slideMaster1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideMaster+xml"/>','<Override PartName="/ppt/slideLayouts/slideLayout1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideLayout+xml"/>','<Override PartName="/ppt/theme/theme1.xml" ContentType="application/vnd.openxmlformats-officedocument.theme+xml"/>']
    for i in range(1,len(slides)+1): types.append(f'<Override PartName="/ppt/slides/slide{i}.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slide+xml"/>')
    (TMP/'[Content_Types].xml').write_text('<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'+''.join(types)+'</Types>',encoding='utf-8')
    (TMP/'_rels/.rels').write_text('''<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="ppt/presentation.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/><Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/extended-properties" Target="docProps/app.xml"/></Relationships>''',encoding='utf-8')
    sids=''.join(f'<p:sldId id="{255+i}" r:id="rId{i}"/>' for i in range(1,len(slides)+1))
    prels=''.join(f'<Relationship Id="rId{i}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slide" Target="slides/slide{i}.xml"/>' for i in range(1,len(slides)+1))
    prels+=f'<Relationship Id="rId{len(slides)+1}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideMaster" Target="slideMasters/slideMaster1.xml"/>'
    (TMP/'ppt/presentation.xml').write_text(f'''<?xml version="1.0" encoding="UTF-8" standalone="yes"?><p:presentation xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"><p:sldMasterIdLst><p:sldMasterId id="2147483648" r:id="rId{len(slides)+1}"/></p:sldMasterIdLst><p:sldIdLst>{sids}</p:sldIdLst><p:sldSz cx="12192000" cy="6858000" type="wide"/><p:notesSz cx="6858000" cy="9144000"/><p:defaultTextStyle><a:defPPr><a:defRPr lang="en-US"/></a:defPPr></p:defaultTextStyle></p:presentation>''',encoding='utf-8')
    (TMP/'ppt/_rels/presentation.xml.rels').write_text(f'''<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">{prels}</Relationships>''',encoding='utf-8')
    master='''<?xml version="1.0" encoding="UTF-8" standalone="yes"?><p:sldMaster xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"><p:cSld><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr></p:spTree></p:cSld><p:clrMap accent1="20D6C2" accent2="47D7A5" accent3="466272" accent4="AAB7C5" accent5="1C2B3D" accent6="F5F7FA" bg1="FFFFFF" bg2="0B1220" tx1="000000" tx2="FFFFFF" hlink="20D6C2" folHlink="AAB7C5"/><p:sldLayoutIdLst><p:sldLayoutId id="1" r:id="rId1"/></p:sldLayoutIdLst><p:txStyles><p:titleStyle/><p:bodyStyle/><p:otherStyle/></p:txStyles></p:sldMaster>'''
    (TMP/'ppt/slideMasters/slideMaster1.xml').write_text(master,encoding='utf-8')
    (TMP/'ppt/slideMasters/_rels/slideMaster1.xml.rels').write_text('''<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout" Target="../slideLayouts/slideLayout1.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/theme" Target="../theme/theme1.xml"/></Relationships>''',encoding='utf-8')
    layout='''<?xml version="1.0" encoding="UTF-8" standalone="yes"?><p:sldLayout xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main" type="blank" preserve="1"><p:cSld name="Blank"><p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/><p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/><a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/></a:xfrm></p:grpSpPr></p:spTree></p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sldLayout>'''
    (TMP/'ppt/slideLayouts/slideLayout1.xml').write_text(layout,encoding='utf-8')
    (TMP/'ppt/slideLayouts/_rels/slideLayout1.xml.rels').write_text('''<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideMaster" Target="../slideMasters/slideMaster1.xml"/></Relationships>''',encoding='utf-8')
    theme='''<?xml version="1.0" encoding="UTF-8" standalone="yes"?><a:theme xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" name="PeraPal"><a:themeElements><a:clrScheme name="PeraPal"><a:dk1><a:srgbClr val="0B1220"/></a:dk1><a:lt1><a:srgbClr val="FFFFFF"/></a:lt1><a:dk2><a:srgbClr val="151F30"/></a:dk2><a:lt2><a:srgbClr val="F4F7F8"/></a:lt2><a:accent1><a:srgbClr val="20D6C2"/></a:accent1><a:accent2><a:srgbClr val="47D7A5"/></a:accent2><a:accent3><a:srgbClr val="466272"/></a:accent3><a:accent4><a:srgbClr val="AAB7C5"/></a:accent4><a:accent5><a:srgbClr val="1C2B3D"/></a:accent5><a:accent6><a:srgbClr val="F5F7FA"/></a:accent6><a:hlink><a:srgbClr val="20D6C2"/></a:hlink><a:folHlink><a:srgbClr val="AAB7C5"/></a:folHlink></a:clrScheme><a:fontScheme name="Aptos"><a:majorFont><a:latin typeface="Aptos Display"/></a:majorFont><a:minorFont><a:latin typeface="Aptos"/></a:minorFont></a:fontScheme><a:fmtScheme name="PeraPal"><a:fillStyleLst><a:solidFill><a:schemeClr val="accent1"/></a:solidFill></a:fillStyleLst><a:lnStyleLst><a:ln w="6350"><a:solidFill><a:schemeClr val="accent1"/></a:solidFill></a:ln></a:lnStyleLst><a:effectStyleLst><a:effectStyle><a:effectLst/></a:effectStyle></a:effectStyleLst><a:bgFillStyleLst><a:solidFill><a:schemeClr val="lt1"/></a:solidFill></a:bgFillStyleLst></a:fmtScheme></a:themeElements></a:theme>'''
    (TMP/'ppt/theme/theme1.xml').write_text(theme,encoding='utf-8')
    for i,slide in enumerate(slides,1):
        (TMP/f'ppt/slides/slide{i}.xml').write_text(slide_xml(slide),encoding='utf-8')
        (TMP/f'ppt/slides/_rels/slide{i}.xml.rels').write_text('''<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout" Target="../slideLayouts/slideLayout1.xml"/></Relationships>''',encoding='utf-8')
    now=datetime.now(timezone.utc).isoformat(timespec='seconds').replace('+00:00','Z')
    (TMP/'docProps/core.xml').write_text(f'''<?xml version="1.0" encoding="UTF-8" standalone="yes"?><cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:dcterms="http://purl.org/dc/terms/" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"><dc:title>PeraPal — Project Presentation</dc:title><dc:subject>Student project presentation</dc:subject><dc:creator>PeraPal Project Team</dc:creator><dcterms:created xsi:type="dcterms:W3CDTF">{now}</dcterms:created></cp:coreProperties>''',encoding='utf-8')
    (TMP/'docProps/app.xml').write_text(f'''<?xml version="1.0" encoding="UTF-8" standalone="yes"?><Properties xmlns="http://schemas.openxmlformats.org/officeDocument/2006/extended-properties" xmlns:vt="http://schemas.openxmlformats.org/officeDocument/2006/docPropsVTypes"><Application>Microsoft PowerPoint</Application><PresentationFormat>Widescreen</PresentationFormat><Slides>{len(slides)}</Slides></Properties>''',encoding='utf-8')
    with ZipFile(OUT,'w',ZIP_DEFLATED) as z:
        for f in TMP.rglob('*'):
            if f.is_file(): z.write(f,f.relative_to(TMP).as_posix())
    print(f'Created {OUT} ({len(slides)} slides, {OUT.stat().st_size:,} bytes)')

write_package()
