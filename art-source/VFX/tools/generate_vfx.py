#!/usr/bin/env python3
"""Generate WoM monochrome VFX textures and exact 4x4 animated PNG sheets.
All artwork is original procedural work generated with numpy/Pillow/scipy.
Runs without network access. Install: pip install numpy pillow scipy.
"""
from __future__ import annotations
import math, json, csv, os, zipfile, textwrap
from pathlib import Path
from collections import Counter
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from PIL import Image, ImageDraw, ImageFont, ImageCms, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
ASSET_ROOT = ROOT / 'game/assets/vfx'
ART = {folder: ASSET_ROOT/folder for folder in ('particles','flipbooks','noise','decals')}
for d in ART.values(): d.mkdir(parents=True,exist_ok=True)
(ROOT/'previews').mkdir(exist_ok=True)
(ROOT/'docs').mkdir(exist_ok=True)
ICC = ImageCms.ImageCmsProfile(ImageCms.createProfile('sRGB')).tobytes()
SEED = 2711
rng=np.random.default_rng(SEED)
INDEX=[]

# PNG writer enforces grayscale RGB with separate alpha, embedded sRGB ICC.
def png_out(path, im, tag, loop=None, fps=None, grid=None):
    assert im.mode=='RGBA' and im.width==im.height and im.width in (64,128,256,512,1024)
    path.parent.mkdir(parents=True, exist_ok=True)
    im.save(path, format='PNG', icc_profile=ICC, optimize=True)
    INDEX.append({'path': str(path.relative_to(ROOT)).replace('\\','/'), 'category':tag,'size':im.width, 'loop':loop, 'fps':fps,'grid':grid})

def grid_xy(n):
    yy,xx = np.mgrid[0:n,0:n].astype(np.float32)
    return ((xx+0.5-n/2)/(n/2), (yy+0.5-n/2)/(n/2))

def clamp(x): return np.clip(x,0,1)

def soften(x,low,hi): return clamp((x-low)/(hi-low))

def smooth(x):
    x=clamp(x)
    return x*x*(3-2*x)

def image_from_field(a,brightness=1.0, border=4, max_alpha=1.0):
    a=np.nan_to_num(a)
    a=clamp(a)*max_alpha
    n=a.shape[0]
    if border:
        a[:border,:]=0; a[-border:,:]=0; a[:,:border]=0; a[:,-border:]=0
    alpha=np.uint8(np.round(a*255))
    lum=np.uint8(np.clip((145+110*np.power(clamp(a),.45))*brightness,0,255))
    # Keep RGB white/gray; zero-out alpha=0 to avoid dark fringes in import.
    rgba=np.stack([lum,lum,lum,alpha],axis=2)
    rgba[alpha==0,:3]=0
    return Image.fromarray(rgba,'RGBA')

def gaussian_blob(n, cx=0,cy=0,sx=.16,sy=None,ang=0):
    if sy is None: sy=sx
    x,y=grid_xy(n)
    dx=x-cx;dy=y-cy
    ang=np.deg2rad(ang)
    u=dx*np.cos(ang)+dy*np.sin(ang)
    v=-dx*np.sin(ang)+dy*np.cos(ang)
    return np.exp(-.5*((u/sx)**2+(v/sy)**2))

def ring_field(n, radius=.60,width=.035,center=(0,0)):
    x,y=grid_xy(n)
    r=np.hypot(x-center[0],y-center[1]);return np.exp(-.5*((r-radius)/width)**2)

def periodic_field(n,seed=0,sigma=10,octaves=(1,3,9,22),weights=(.5,.27,.14,.09)):
    generator=np.random.default_rng(seed)
    out=np.zeros((n,n),np.float32)
    for s,w in zip(octaves,weights):
        a=generator.random((n,n),dtype=np.float32)
        blur=gaussian_filter(a,sigma*s,mode='wrap')
        std=max(float(blur.std()),1e-5)
        out+=(blur-float(blur.mean()))/std*w
    return out

def get_tile_noise(n, seed=20,blur=4):
    b=periodic_field(n,seed,octaves=(1,2,5,10),weights=(.48,.27,.17,.08))
    b=gaussian_filter(b,blur,mode='wrap')
    return b/max(float(np.std(b)),.01)

def rotated(x,y,theta):
    c=np.cos(theta);s=np.sin(theta)
    return x*c+y*s,-x*s+y*c

def sd_segment(x,y,ax,ay,bx,by):
    vx=bx-ax;vy=by-ay
    p=clamp(((x-ax)*vx+(y-ay)*vy)/(vx*vx+vy*vy+1e-10))
    return np.hypot(x-(ax+p*vx),y-(ay+p*vy))

def stroke_field(n, pts,width=.03):
    x,y=grid_xy(n);f=np.zeros((n,n),np.float32)
    for (ax,ay),(bx,by) in zip(pts[:-1],pts[1:]):
        f=np.maximum(f,np.exp(-.5*(sd_segment(x,y,ax,ay,bx,by)/width)**2))
    return f

def img_stroke(n, paths, width=4,soft=1.2):
    S=2
    hi=Image.new('L',(n*S,n*S),0);d=ImageDraw.Draw(hi)
    for path in paths:
        px=[((x+1)*n*S/2,(y+1)*n*S/2) for x,y in path]
        d.line(px, fill=240, width=max(2,round(width*S)),joint='curve')
    if soft: hi=hi.filter(ImageFilter.GaussianBlur(soft*S))
    return np.asarray(hi.resize((n,n),Image.Resampling.LANCZOS),dtype=np.float32)/255

def poly_field(n,points,soft=1.5):
    S=2
    mask=Image.new('L',(n*S,n*S),0);d=ImageDraw.Draw(mask)
    pts=[((x+1)*n*S/2,(y+1)*n*S/2) for x,y in points]
    d.polygon(pts,fill=255)
    if soft: mask=mask.filter(ImageFilter.GaussianBlur(soft*S))
    return np.asarray(mask.resize((n,n),Image.Resampling.LANCZOS),dtype=np.float32)/255

def composite(*fields):
    out=np.zeros_like(fields[0])
    for f in fields: out=1-(1-out)*(1-clamp(f))
    return clamp(out)

def flame_shape(n, phase=0):
    x,y=grid_xy(n)
    # root at y=.65, pointed upward at y=-.79 with undulating flanks
    v=clamp((.73-y)/1.5)
    wind=.06*np.sin(v*8+phase)+.07*np.sin(v*3-phase)*v
    narrowing=np.maximum(0.01,(1-v)**.70)
    w=(.24*narrowing+.025)*(.94+.11*np.sin(2*np.pi*v*2+phase))
    body=smooth((w-np.abs(x-wind))/.032)*smooth((v-.02)/.14)*smooth((.97-v)/.06)
    hot=np.exp(-.5*((x-wind)/np.maximum(.035,w*.5))**2)*smooth((v-.05)/.14)*smooth((.91-v)/.11)
    tendril=stroke_field(n,[(-.20,.48),(-.25,.15),(-.13,-.23),(-.10,-.52)],.035)
    return clamp(body*.60 +hot*.5 +tendril*.16)

def shard_shape(n, angle=-40):
    shape=[(-.26,.49),(-.09,-.35),(.03,-.65),(.22,-.15),(.25,.48),(.04,.31)]
    a=np.deg2rad(angle);ca=np.cos(a);sa=np.sin(a)
    pts=[(px*ca-py*sa,px*sa+py*ca) for px,py in shape]
    poly=poly_field(n,pts,1.0)
    x,y=grid_xy(n);edge=stroke_field(n,[pts[0],pts[1],pts[2],pts[3],pts[4]],.014)
    core=gaussian_blob(n,sx=.07,sy=.28,ang=angle)
    return composite(poly*.68,edge*.42,core*.35)

def lightning_shape(n, seed=7,phase=0):
    gen=np.random.default_rng(seed)
    xs=np.linspace(-.55,.5,7)
    ys=np.linspace(.52,-.50,7)
    ys+=gen.uniform(-.12,.12,7)
    # periodic oscillation of bolt, deterministic across first and last frame
    ys[1:-1]+=.06*np.sin(phase+np.arange(1,6)*1.7)
    path=list(zip(xs,ys))
    f=stroke_field(n,path,.016)*.95
    f=composite(f,stroke_field(n,path,.054)*.27)
    for j in [2,4]:
        a=path[j]; b=(a[0]+.17, a[1]+.18+gen.uniform(-.08,.08))
        f=composite(f,stroke_field(n,[a,b],.018)*.62)
    return f

def star_shape(n,points=5,rotation=0):
    x,y=grid_xy(n)
    r=np.hypot(x,y);theta=np.arctan2(y,x)+rotation
    spike=np.clip(np.cos(points*theta)**22,0,1)
    glow=np.exp(-(r/.28)**2)*.55
    rays=spike*np.exp(-(r/.52)**1.8)
    return composite(glow,rays*.98)

def particle(name,n=128,phase=0):
    x,y=grid_xy(n);r=np.hypot(x,y);ang=np.arctan2(y,x)
    if name=='glow_soft': a=gaussian_blob(n,sx=.27)**.85
    elif name=='glow_core': a=composite(gaussian_blob(n,sx=.12),gaussian_blob(n,sx=.35)*.28)
    elif name=='spark_soft': a=composite(gaussian_blob(n,sx=.085),gaussian_blob(n,sx=.18)*.15)
    elif name=='spark_sharp': a=star_shape(n,4,np.pi/4)
    elif name=='spark_cross': a=star_shape(n,4,0)
    elif name=='spark_streak': a=composite(gaussian_blob(n,sx=.38,sy=.038,ang=-35),gaussian_blob(n,sx=.18,sy=.017,ang=-35))
    elif name=='ember_speck': a=composite(gaussian_blob(n,sx=.07,sy=.13,ang=15),gaussian_blob(n,sx=.10)*.25)
    elif name=='energy_orb':
        a=composite(gaussian_blob(n,sx=.21)*.75, ring_field(n,.18,.018)*.35,gaussian_blob(n,cx=-.04,cy=-.06,sx=.09)*.32)
    elif name=='magic_ribbon':
        pts=[(-.75,.43),(-.50,.10),(-.16,.01),(.13,-.13),(.40,-.41),(.72,-.48)]
        a=composite(stroke_field(n,pts,.033),stroke_field(n,pts,.12)*.2)
    elif name=='flame_tongue': a=flame_shape(n,phase)
    elif name=='fireball_core':
        a=composite(gaussian_blob(n,sx=.25,sy=.23)*.79,star_shape(n,7,phase)*.23)
    elif name=='smoke_puff':
        noise=get_tile_noise(n,81,1.5)
        a=clamp(.46+.24*noise)*np.exp(-(r/.59)**3)*.73
    elif name=='smoke_wisp':
        noise=get_tile_noise(n,82,2)
        p=stroke_field(n,[(-.2,.75),(-.28,.27),(.1,-.18),(.03,-.74)],.16)
        a=clamp(p*(.55+.17*noise))*np.exp(-(r/.76)**5)
    elif name=='dust_puff':
        a=clamp(gaussian_blob(n,cx=-.19,cy=.09,sx=.22)*.42+gaussian_blob(n,cx=.15,cy=.03,sx=.20)*.43+gaussian_blob(n,cx=.02,cy=-.2,sx=.16)*.42)
    elif name=='ice_shard': a=shard_shape(n,25)
    elif name=='ice_chip':
        a=poly_field(n,[(-.26,-.10),(-.05,-.37),(.23,-.10),(.18,.30),(-.19,.28)],1.2)*.8
    elif name=='snow_speck': a=star_shape(n,6)
    elif name=='lightning_branch': a=lightning_shape(n,72)
    elif name=='lightning_arc':
        pts=[(-.55,.39),(-.31,.17),(-.39,-.07),(-.03,.04),(.20,-.34),(.51,-.41)]
        a=composite(stroke_field(n,pts,.014),stroke_field(n,pts,.055)*.22)
    elif name=='electric_spark': a=composite(star_shape(n,4,.3),lightning_shape(n,2)*.38)
    elif name=='impact_star': a=star_shape(n,7)
    elif name=='impact_shock': a=composite(ring_field(n,.34,.020),gaussian_blob(n,sx=.20)*.25)
    elif name=='hit_ring': a=ring_field(n,.47,.032)
    elif name=='slash_arc':
        th=np.arctan2(y,x); ar=smooth((th+.4)/.22)*smooth((2.5-th)/.24)
        a=ring_field(n,.45,.045)*ar
    elif name=='wind_swoosh':
        arc=ring_field(n,.44,.042)
        a=arc*(.36+.64*clamp(np.cos(3*ang+1.5)))
    elif name=='charge_trail': a=composite(gaussian_blob(n,sx=.43,sy=.052,ang=25),gaussian_blob(n,sx=.3,sy=.020,ang=25))
    elif name=='shield_glint':
        pts=[(-.38,-.36),(.0,-.54),(.38,-.36),(.32,.20),(0,.50),(-.32,.20),(-.38,-.36)]
        a=composite(stroke_field(n,pts,.027),gaussian_blob(n,cx=-.18,cy=-.24,sx=.13,sy=.05,ang=-50)*.28)
    elif name=='chain_link':
        # single rotated chain link (for ring spawning on bind)
        xx,yy=rotated(x,y,.72)
        rr=np.hypot(xx/.3,yy/.16)
        a=np.exp(-.5*((rr-1)/.17)**2)
    elif name=='armor_glint': a=composite(star_shape(n,4,.1),stroke_field(n,[(-.49,.51),(.48,-.45)],.025)*.45)
    elif name=='debris_fragment':
        a=poly_field(n,[(-.39,.27),(-.28,-.22),(.08,-.45),(.38,-.02),(.24,.37)],1.2)*.78
    elif name=='blood_drop':
        a=composite(gaussian_blob(n,cx=.02,cy=.10,sx=.12,sy=.20),poly_field(n,[(-.07,0),(.02,-.46),(.11,0)],2)*.6)
    elif name=='blood_spray':
        gen=np.random.default_rng(9)
        a=np.zeros((n,n),np.float32)
        for i in range(11):
            rad=gen.uniform(.15,.68); theta=gen.uniform(-np.pi*1.1,np.pi*.32)
            a=np.maximum(a,gaussian_blob(n,cx=rad*np.cos(theta),cy=rad*np.sin(theta),sx=gen.uniform(.025,.073))*.75)
    elif name=='ground_crack_fragment':
        a=stroke_field(n,[(-.58,.26),(-.31,.18),(-.22,-.11),(.05,.02),(.36,-.26),(.62,-.25)],.022)
    elif name=='battle_aura':
        a=composite(ring_field(n,.41,.027)*.75,star_shape(n,8)*.22)
    elif name=='orbital_dots':
        a=np.zeros((n,n),np.float32)
        for i in range(6):
            th=i*np.pi/3
            a=np.maximum(a,gaussian_blob(n,cx=.46*np.cos(th),cy=.46*np.sin(th),sx=.063)*.87)
    elif name=='radial_sparkle': a=composite(star_shape(n,8)*.65, gaussian_blob(n,sx=.16)*.35)
    else: raise KeyError(name)
    return image_from_field(a,border=3,brightness=.93 if 'smoke' in name or 'dust' in name else 1)

PARTICLES={
'glow_soft':128,'glow_core':128,'spark_soft':64,'spark_sharp':64,'spark_cross':64,'spark_streak':128,'ember_speck':64,
'energy_orb':128,'magic_ribbon':128,'flame_tongue':128,'fireball_core':128,'smoke_puff':256,'smoke_wisp':256,'dust_puff':128,
'ice_shard':128,'ice_chip':64,'snow_speck':64,'lightning_branch':128,'lightning_arc':128,'electric_spark':64,'impact_star':128,
'impact_shock':128,'hit_ring':128,'slash_arc':128,'wind_swoosh':128,'charge_trail':128,'shield_glint':128,'chain_link':128,
'armor_glint':64,'debris_fragment':128,'blood_drop':64,'blood_spray':128,'ground_crack_fragment':128,'battle_aura':128,
'orbital_dots':128,'radial_sparkle':64
}
for name,n in PARTICLES.items(): png_out(ART['particles']/f'{name}.png',particle(name,n),'particle')

# Flipbook frame generator; per-cell centered with 4px padding; loop indexes end at start.
def flip_frame(kind,k,n=128):
    x,y=grid_xy(n);r=np.hypot(x,y);theta=np.arctan2(y,x)
    loop=kind.endswith('_loop')
    ph=2*np.pi*k/(15 if loop else 16)
    t=k/15
    env=np.sin(np.pi*min(t,1))**.7
    if kind=='flame_loop':
        a=flame_shape(n,ph)*(.8+.12*np.sin(ph))
        a=composite(a,gaussian_blob(n,cx=.13*np.sin(ph),cy=.26,sx=.19,sy=.22)*.28)
    elif kind=='smoke_loop':
        noise=get_tile_noise(n,14,2.2)
        # deterministic periodic displacement using tiny loop orbital shift
        from scipy.ndimage import shift
        rotated_noise=np.roll(np.roll(noise,round(np.sin(ph)*4),axis=0),round(np.cos(ph)*4),axis=1)
        plume=gaussian_blob(n,cx=.09*np.sin(ph),cy=-.05+.055*np.cos(ph),sx=.42,sy=.45)
        a=plume*clamp(.35+.14*rotated_noise)
    elif kind=='lightning_loop':
        a=lightning_shape(n,51,ph)*(.75+.25*np.cos(ph)**2)
    elif kind=='arcane_pulse_loop':
        radius=.39+.05*np.sin(ph)
        a=composite(ring_field(n,radius,.027),gaussian_blob(n,sx=.26)*(.25+.12*np.cos(ph)))
    elif kind=='wind_swirl_loop':
        th=theta+ph
        a=ring_field(n,.42,.045)*(.33+.67*clamp(np.cos(3*th))**4)
        a=composite(a,ring_field(n,.22,.018)*(.28+.15*np.cos(2*ph)))
    elif kind=='shield_shimmer_loop':
        pts=[(-.40,-.37),(0,-.54),(.40,-.37),(.33,.15),(0,.51),(-.33,.15),(-.40,-.37)]
        shield=stroke_field(n,pts,.03)
        gleam=gaussian_blob(n,cx=.42*np.sin(ph),cy=0,sx=.06,sy=.4,ang=-25)*.34
        a=composite(shield*.82,gleam)
    elif kind=='teleport_wisp_loop':
        a=ring_field(n,.37,.027)*(.45+.45*clamp(np.cos(theta*3-ph)))
        a=composite(a,gaussian_blob(n,cx=.10*np.cos(ph),cy=.10*np.sin(ph),sx=.2)*.38)
    elif kind=='frenzy_aura_loop':
        a=ring_field(n,.40,.026)*(.48+.46*(np.sin(theta*6-ph)**2))
        a=composite(a,star_shape(n,6,ph*.25)*.20)
    elif kind=='explosion_burst':
        rad=.07+.48*t
        flash=np.exp(-((r-rad)/(.095+.04*t))**2)*env
        rays=star_shape(n,8,.12*t)*env*.35
        a=composite(flash,rays,gaussian_blob(n,sx=.18+.3*t)*env*.3)
    elif kind=='ice_burst':
        pieces=[]
        for i in range(8):
            th=i*np.pi/4+.04
            radius=.06+.57*t
            cx=radius*np.cos(th);cy=radius*np.sin(th)
            piece=gaussian_blob(n,cx=cx,cy=cy,sx=.036+.01*t,sy=.125,ang=th*180/np.pi+90)
            pieces.append(piece)
        a=np.max(np.stack(pieces),axis=0)*env
        a=composite(a,gaussian_blob(n,sx=.16)*env*.28)
    elif kind=='dust_burst':
        a=np.zeros((n,n),np.float32)
        for i in range(9):
            th=(i+.22)*2*np.pi/9
            radius=.07+.39*t
            a=np.maximum(a,gaussian_blob(n,cx=radius*np.cos(th),cy=radius*np.sin(th),sx=.09+.09*t)*env*.55)
        a=composite(a,ring_field(n,.1+.5*t,.03+.03*t)*env*.2)
    elif kind=='slash_swipe':
        # draw progressive slash arc
        start=-2.8; end=start+5.0*t
        a=np.zeros((n,n),np.float32)
        for u in np.linspace(start,end,60):
            px=.43*np.cos(u); py=.38*np.sin(u)
            a=np.maximum(a,gaussian_blob(n,cx=px,cy=py,sx=.044)*env)
    elif kind=='blood_spray':
        a=np.zeros((n,n),np.float32)
        gen=np.random.default_rng(8)
        for i in range(13):
            th=gen.uniform(-3.0,.5); dist=gen.uniform(.21,.73)*(.17+.83*t)
            a=np.maximum(a,gaussian_blob(n,cx=dist*np.cos(th),cy=dist*np.sin(th),sx=gen.uniform(.027,.08))*env)
    elif kind=='ground_wave':
        a=ring_field(n,.02+.62*t,.025+.02*t)*env
    elif kind=='chain_snap':
        base=stroke_field(n,[(-.6,.35),(-.3,.18),(0,0),(.31,-.17),(.58,-.42)],.034)
        a=base*env
        if t>.43:
            sep=(t-.43)*.26
            a=stroke_field(n,[(-.6-sep,.35),(-.3-sep,.18)],.035)*env+stroke_field(n,[(.31+sep,-.17),(.58+sep,-.42)],.035)*env
    else: raise KeyError(kind)
    # enforce 4 px safety border in each frame
    return image_from_field(a,border=4,brightness=.93 if kind=='smoke_loop' else 1)

FLIPBOOKS={
'flame_loop':(16,True),'smoke_loop':(12,True),'lightning_loop':(20,True),
'arcane_pulse_loop':(16,True),'wind_swirl_loop':(16,True),'shield_shimmer_loop':(12,True),
'teleport_wisp_loop':(16,True),'frenzy_aura_loop':(16,True),
'explosion_burst':(24,False),'ice_burst':(20,False),'dust_burst':(18,False),
'slash_swipe':(24,False),'blood_spray':(20,False),'ground_wave':(18,False),'chain_snap':(18,False)
}
for kind,(fps,loop) in FLIPBOOKS.items():
    sheet=Image.new('RGBA',(512,512),(0,0,0,0))
    for i in range(16): sheet.paste(flip_frame(kind,i),(i%4*128,i//4*128))
    png_out(ART['flipbooks']/f'{kind}_4x4_{fps}fps.png',sheet,'flipbook',loop=loop,fps=fps,grid=[4,4])

# Fully opaque, grayscale, seamless periodic noise maps.
for name in ['cloud_noise','cellular_noise','streak_noise']:
    n=512
    x,y=grid_xy(n)
    if name=='cloud_noise':
        z=periodic_field(n,51,octaves=(1,3,7,17),weights=(.55,.25,.14,.06))
        z=gaussian_filter(z,.9,mode='wrap')
    elif name=='cellular_noise':
        gen=np.random.default_rng(118)
        pts=gen.random((32,2))
        xx,yy=np.meshgrid((np.arange(n)+.5)/n,(np.arange(n)+.5)/n)
        d0=np.full((n,n),1e9,np.float32); d1=np.full_like(d0,1e9)
        for px,py in pts:
            dx=np.abs(xx-px); dy=np.abs(yy-py)
            dx=np.minimum(dx,1-dx);dy=np.minimum(dy,1-dy)
            dd=dx*dx+dy*dy
            lower=dd<d0
            d1=np.where(lower,d0,np.minimum(d1,dd))
            d0=np.minimum(d0,dd)
        z=(np.sqrt(d1)-np.sqrt(d0))
        z=(z-float(np.mean(z)))/float(np.std(z))
    else:
        wave=np.sin(2*np.pi*(3*y+1.2*np.sin(2*np.pi*x)))
        wave+=.45*np.sin(2*np.pi*(8*y-2*x+.17*np.cos(2*np.pi*y)))
        z=wave + .42*periodic_field(n,22,octaves=(1,2,6),weights=(.55,.31,.14))
        z=(z-float(z.mean()))/float(z.std())
    z=clamp(.50+.18*z)
    # Blend the wrapped samples to exactly matching edge values; removes 1-px seam
    # under Godot texture repeat (including bilinear filtering).
    for i in range(12):
        weight=(1-i/12)**2
        middle=(z[:,i]+z[:,-i-1])*.5
        z[:,i]=z[:,i]*(1-weight)+middle*weight
        z[:,-i-1]=z[:,-i-1]*(1-weight)+middle*weight
    for i in range(12):
        weight=(1-i/12)**2
        middle=(z[i,:]+z[-i-1,:])*.5
        z[i,:]=z[i,:]*(1-weight)+middle*weight
        z[-i-1,:]=z[-i-1,:]*(1-weight)+middle*weight
    im=Image.fromarray(np.stack([np.uint8(z*255)]*3+[np.full((n,n),255,np.uint8)],axis=2),'RGBA')
    png_out(ART['noise']/f'{name}_tile.png',im,'noise')

# Top-down geometrically centered circular markings (white-on-transparent).
def make_decal(kind,n=512):
    x,y=grid_xy(n);r=np.hypot(x,y);th=np.arctan2(y,x)
    # width >=4-6 physical pixels
    px=2/n; width=4.0*px
    line=lambda rad,w=width: np.exp(-.5*((r-rad)/w)**2)
    rim=.72
    main=line(rim)
    if kind=='ground_target_ring':
        tick=(np.clip(np.cos(th*4)**24,0,1))*line(rim-.06,width*2)
        a=composite(main, tick*.66, line(.08,width)*.55)
    elif kind=='ground_warning_ring':
        a=composite(line(rim,width*1.3),line(rim-.08,width*.8)*.55)
        a=composite(a,clamp(np.sin(12*th)**14)*line(.59,width*2)*.58)
    elif kind=='ground_soft_ring': a=line(rim,width*1.3)*.68
    elif kind=='ground_spell_ring':
        a=composite(main,line(.60,width*.8)*.61,clamp(np.cos(8*th)**24)*line(.66,width*1.3)*.7)
    elif kind=='ground_pulse_ring': a=composite(line(.37,width),line(.65,width*1.2)*.81,line(.14,width*.65)*.6)
    elif kind=='ground_fire_zone':
        wav=.66+.024*np.sin(12*th)
        a=composite(np.exp(-.5*((r-wav)/width)**2),line(.42,width*.7)*.25)
        a*=smooth((rim-r)/.02)
    elif kind=='ground_frost_zone':
        a=main*.68
        for i in range(8):
            t=i*np.pi/4
            a=composite(a,stroke_field(n,[(.2*np.cos(t),.2*np.sin(t)),(.56*np.cos(t+.1),.56*np.sin(t+.1))],width*1.1)*.58)
        a*=smooth((rim+.02-r)/.025)
    elif kind=='ground_storm_zone':
        a=main*.83
        a=composite(a,ring_field(n,.41,width*.7)*.45)
        for i in range(6):
            t=i*np.pi/3
            a=composite(a,stroke_field(n,[(.18*np.cos(t),.18*np.sin(t)),(.35*np.cos(t+.08),.35*np.sin(t+.08)),(.55*np.cos(t+.17),.55*np.sin(t+.17))],width*.9)*.56)
        a*=smooth((rim+.02-r)/.02)
    elif kind=='ground_earthquake':
        a=main*.8
        gen=np.random.default_rng(32)
        for i in range(14):
            theta=2*np.pi*i/14
            start=.11; end=.56+gen.uniform(-.04,.08)
            pts=[]
            for k in range(4):
                rr=start+(end-start)*k/3; off=gen.uniform(-.09,.09)
                pts.append((rr*np.cos(theta+off),rr*np.sin(theta+off)))
            a=composite(a,stroke_field(n,pts,width*.9)*.80)
        a*=smooth((rim+.03-r)/.025)
    elif kind=='ground_whirlwind':
        a=main*.68
        for i in range(3):
            tp=th-(i*2*np.pi/3)
            spr=.31+.12*np.sin(tp)
            a=composite(a,np.exp(-.5*((r-spr)/width*1.2)**2)*clamp(np.cos(tp))*.35)
    elif kind=='ground_charge_impact':
        a=composite(line(.62,width*1.3),line(.2,width*.8)*.7)
        for i in range(6):
            t=i*np.pi/3
            a=composite(a,stroke_field(n,[(.31*np.cos(t),.31*np.sin(t)),(.55*np.cos(t),.55*np.sin(t))],width*.85)*.42)
    elif kind=='ground_teleport':
        a=composite(line(.67,width*1.4),line(.48,width*.95)*.75,line(.22,width*.7)*.52)
    elif kind=='ground_fill_soft':
        a=clamp((.7-r)/.18)*.42
        a*=smooth((rim-r)/.03)
    else: raise KeyError(kind)
    return image_from_field(a,border=4)

DECALS={
'ground_target_ring':256,'ground_warning_ring':512,'ground_soft_ring':256,'ground_spell_ring':256,
'ground_pulse_ring':256,'ground_fire_zone':512,'ground_frost_zone':512,'ground_storm_zone':512,
'ground_earthquake':512,'ground_whirlwind':512,'ground_charge_impact':256,'ground_teleport':256,'ground_fill_soft':256
}
for name,n in DECALS.items():png_out(ART['decals']/f'{name}.png',make_decal(name,n),'decal')

# Ability mappings directly from prior exported Mage/Warrior icon manifests.
# Local copies of previous class ability manifests make this tool reproducible offline.
source={
 'mage':json.loads((ROOT/'docs/reference_ability_manifests/mage_icons.json').read_text(encoding='utf-8'))['icons'],
 'warrior':json.loads((ROOT/'docs/reference_ability_manifests/warrior_icons.json').read_text(encoding='utf-8'))['icons']
}

P='game/assets/vfx/particles/'
F='game/assets/vfx/flipbooks/'
D='game/assets/vfx/decals/'
N='game/assets/vfx/noise/'

def p(n): return P+n+'.png'
def d(n): return D+n+'.png'
def f(n):
    fps=FLIPBOOKS[n][0]
    return F+f'{n}_4x4_{fps}fps.png'
def noise(n): return N+n+'_tile.png'

# Return VFX recommended textures by BASE family for either class;
# empty phases mean the effect should be handled by regular Godot systems, not invent special VFX.
def mage_recipe(family, spec):
    palette={'arcane':'arcane','fire':'fire','frost':'frost','lightning':'lightning'}
    spec=str(spec)
    # each role describes suggested effect composition, not baked premultiplied image
    shot={'arcane':('energy_orb','magic_ribbon','arcane_pulse_loop'),
          'fire':('fireball_core','flame_tongue','flame_loop'),
          'frost':('ice_shard','snow_speck','ice_burst'),
          'lightning':('lightning_branch','electric_spark','lightning_loop')}
    core,secondary,flip=shot[spec]
    res={'school_tint':palette[spec], 'cast':[], 'projectile':[], 'impact':[], 'persistent':[], 'ground':[], 'noise':[], 'implementation_notes_de':[]}
    if family=='Magisches Geschoss':
        res['cast']=[p('glow_soft'),p('spark_soft')]
        res['projectile']=[p(core),p(secondary), f(flip)]
        res['impact']=[p('impact_star'),p('hit_ring')]
        if spec=='fire':res['persistent']=[p('ember_speck'),f('flame_loop')];res['implementation_notes_de']=['Bei Treffer 1 Brand auftragen (Code), kein Stapeltext in der Textur']
        elif spec=='frost':res['persistent']=[p('ice_chip'),p('snow_speck')];res['implementation_notes_de']=['30 % Verlangsamung für 6 s (Code)']
        elif spec=='lightning':res['impact']+=[p('lightning_arc')];res['implementation_notes_de']=['1 Ladung aufs Ziel; höhere Manakosten (Code)']
    elif family=='Magische Berührung':
        res['cast']=[p('glow_core'),p('spark_soft')]
        res['impact']=[p('energy_orb'),p(secondary),f('arcane_pulse_loop') if spec=='arcane' else f(flip)]
        res['persistent']=[f('flame_loop') if spec=='fire' else p('snow_speck') if spec=='frost' else p('orbital_dots')]
        res['implementation_notes_de']=[{'arcane':'DoT 8 s','fire':'+2 Brand-Stapel','frost':'DoT + Verlangsamung','lightning':'+2 Ladungen'}[spec]+' (Code)']
    elif family=='Magischer Einschlag':
        res['cast']=[p('glow_core'),p('spark_streak')]
        res['impact']=[p('impact_shock'),p('radial_sparkle'),f({'arcane':'explosion_burst','fire':'explosion_burst','frost':'ice_burst','lightning':'lightning_loop'}[spec])]
        if spec=='fire':res['projectile']=[p('fireball_core'),p('charge_trail')];res['implementation_notes_de']=['Brand-Stapel beim Treffer explodieren lassen (Code)']
        if spec=='frost':res['persistent']=[p('ice_chip'),f('ice_burst')];res['ground']=[d('ground_frost_zone')];res['implementation_notes_de']=['Eisfläche 6 s mit DoT/Verlangsamung aus Code']
        if spec=='lightning':res['impact']+=[p('lightning_branch')];res['implementation_notes_de']=['Ladungen verbrauchen; auf ein weiteres Ziel springen (Code)']
    elif family=='Magischer Schild':
        res['cast']=[p('shield_glint'),f('shield_shimmer_loop')]
        res['persistent']=[p('shield_glint'),p('glow_soft')]
        res['implementation_notes_de']=[{'arcane':'Absorptionsschild','fire':'Angreifer bekommen 1 Brand','frost':'Nahkampfangreifer verlangsamen','lightning':'Angreifer bekommen 1 Ladung'}[spec]+' (Code)']
    elif family=='Magischer Schritt':
        res['cast']=[f('teleport_wisp_loop'),p('spark_streak')]
        res['impact']=[p('glow_core'),p(secondary),f('arcane_pulse_loop')]
        res['ground']=[d('ground_teleport')]
        res['implementation_notes_de']=['15 m vorwärts teleportieren über Gameplay-Code; Spezialisation beeinflusst nur Farbe/Aussehen']
    elif family=='Magische Nova':
        res['cast']=[p('glow_core'),f('arcane_pulse_loop')]
        res['impact']=[p('impact_shock'),p(secondary),f('ground_wave')]
        res['ground']=[d({'arcane':'ground_spell_ring','fire':'ground_fire_zone','frost':'ground_frost_zone','lightning':'ground_storm_zone'}[spec])]
        res['implementation_notes_de']=[{'arcane':'8 m AoE','fire':'+1 Brand auf Getroffene','frost':'60 % Verlangsamung für 4 s','lightning':'5 m AoE, +1 Ladung auf Getroffene'}[spec]+' (Code)']
    elif family=='Magische Fessel':
        res['cast']=[p('magic_ribbon')]
        res['impact']=[p('chain_link'),f('chain_snap')]
        res['persistent']=[p('chain_link'),p('glow_soft')]
        res['implementation_notes_de']=['Kontrolle 6 s, bricht bei Schaden; Elementvariante nur optisch']
    else:raise KeyError(family)
    if spec in ('arcane','frost'):
        res['noise']=[noise('cloud_noise')]
    elif spec=='fire':res['noise']=[noise('streak_noise')]
    else:res['noise']=[noise('cellular_noise')]
    return res

def warrior_recipe(family,spec,eng):
    spec=str(spec)
    res={'school_tint':'physical', 'cast':[], 'projectile':[], 'impact':[], 'persistent':[], 'ground':[], 'noise':[], 'implementation_notes_de':[]}
    if family=='Hieb':
        res['cast']=[p('slash_arc'),p('charge_trail')]
        res['impact']=[p('impact_star'),f('slash_swipe')]
        if spec=='bulwark': res['impact']+=[p('shield_glint')]
        if spec=='berserker': res['cast']+=[p('spark_streak')];res['implementation_notes_de']=['Zwei schnelle Schläge (Timing/VFX per Code), erzeugt 12 Wut']
        if spec=='battle_master': res['impact']+=[p('blood_drop')];res['persistent']=[f('blood_spray')];res['implementation_notes_de']=['1 Tiefe Wunde auftragen (Code)']
    elif family=='Spott':
        res['cast']=[p('wind_swoosh'),f('arcane_pulse_loop')]
        res['impact']=[p('hit_ring')]
        res['implementation_notes_de']=['Spott/Bedrohung und 3 s Zielwahl bleiben im Code; Varianten nur Aussehen']
    elif family=='Schildschlag':
        if spec in ('base','bulwark'):
            res['cast']=[p('shield_glint'),p('charge_trail')]
            res['impact']=[p('impact_shock'),p('armor_glint'),f('dust_burst')]
            res['implementation_notes_de']=['Benötigt Schild; ohne Schild deaktiviert und „Benötigt einen Schild“ anzeigen']
        else:
            res['cast']=[p('slash_arc'),p('spark_streak')]
            res['impact']=[p('impact_star'),f('slash_swipe')]
            if spec=='battle_master':res['impact']+=[p('blood_drop')];res['implementation_notes_de']=['Tödlicher Stoß: -50 % erhaltene Heilung 8 s (Code)']
            else:res['implementation_notes_de']=['Wutschlag ohne Schild; erzeugt 15 Wut (Code)']
    elif family=='Kampfschrei':
        res['cast']=[p('battle_aura'),f('arcane_pulse_loop')]
        res['persistent']=[p('glow_soft'),p('orbital_dots')]
        res['ground']=[d('ground_soft_ring')]
        res['implementation_notes_de']=[{'base':'+10 % Kampfkraft','bulwark':'+10 % Rüstung zusätzlich','berserker':'+1 Raserei zusätzlich','battle_master':'+5 % kritische Trefferchance zusätzlich'}[spec]+' (Code)']
    elif family=='Sturmangriff':
        res['cast']=[p('charge_trail'),p('dust_puff')]
        res['impact']=[p('impact_shock'),f('dust_burst')]
        res['ground']=[d('ground_charge_impact')]
        res['implementation_notes_de']=['8–25 m Sprung, 1 s Betäubung und Wut-Zuwachs im Code; Varianten nur optisch']
    elif family=='Zerschmettern':
        res['cast']=[p('slash_arc'),f('slash_swipe')]
        res['impact']=[p('impact_star'),p('debris_fragment'),f('explosion_burst')]
        res['ground']=[d('ground_charge_impact')]
        if spec=='bulwark':res['cast']=[p('shield_glint')];res['implementation_notes_de']=['Vergeltung nur während Rache-Proc (5 s); 0 Wut (Code)']
        if spec=='berserker':res['persistent']=[f('frenzy_aura_loop')];res['implementation_notes_de']=['Raserei-Schlag: +1 Raserei, 30 Wut (Code)']
        if spec=='battle_master':res['impact']+=[p('blood_spray')];res['implementation_notes_de']=['Hinrichten nur bei Ziel unter 20 % Leben, Wutboni (Code)']
    elif family=='Donnerknall':
        res['cast']=[p('impact_shock')]
        res['impact']=[f('ground_wave'),p('dust_puff')]
        res['ground']=[d('ground_earthquake') if spec=='battle_master' else d('ground_whirlwind') if spec=='berserker' else d('ground_warning_ring')]
        if spec=='berserker':res['cast']=[p('wind_swoosh'),f('wind_swirl_loop')];res['impact']=[p('slash_arc'),f('slash_swipe')];res['implementation_notes_de']=['Wirbelwind 8 m, keine Verlangsamung (Code)']
        elif spec=='battle_master':res['impact']+=[p('ground_crack_fragment'),f('dust_burst')];res['implementation_notes_de']=['Erdbeben: 6 s Bodenfläche und 1 Tiefe Wunde (Code)']
        elif spec=='bulwark':res['implementation_notes_de']=['Donnerknall: zusätzlich -10 % Angriffstempo (Code)']
        else:res['implementation_notes_de']=['Donnerknall: 20 % Verlangsamung 6 s (Code)']
    elif family=='Letztes Gefecht':
        res['cast']=[p('battle_aura'),f('shield_shimmer_loop')]
        res['persistent']=[p('glow_soft'),p('shield_glint')]
        if spec=='bulwark':res['implementation_notes_de']=['Schildwall: 40 % weniger erlittenen Schaden (Code)']
        else:res['implementation_notes_de']=['30 % maximales Leben für 15 s (Code)']
    else: raise KeyError(family)
    # generic stone/warrior VFX neutral white tint only; colored by gameplay
    res['noise']=[noise('streak_noise') if family in ['Hieb','Sturmangriff','Zerschmettern'] else noise('cloud_noise')]
    return res

# Map all 60 entries to shared texture recipes. Preserve exactly the IDs from prior icon packages.
abilities=[]
for a in source['mage']:
    family=a['base_spell_de'];spec=a['specialization']; rec=mage_recipe(family,spec)
    abilities.append({'class':'mage','specialization':spec,'ability_id':a['english_id'],'ability_name_de':a['display_name_de'],
                      'base_ability_de':family,'ui_icon_path':a['icon_path'],**rec})
for a in source['warrior']:
    family=a['base_ability_de'];spec=a['specialization']; rec=warrior_recipe(family,spec,a['english_id'])
    abilities.append({'class':'warrior','specialization':spec,'ability_id':a['english_id'],'ability_name_de':a['display_name_de'],
                      'base_ability_de':family,'ui_icon_path':a['icon_path'],**rec})
assert len(abilities)==60

# Buff/debuff/proc mechanics from the supplied class lists; share textures instead of baking school colors.
STATUS_EFFECTS=[
 {'id':'brand','class':'mage','name_de':'Brand','textures':[p('ember_speck'),f('flame_loop'),p('orbital_dots')], 'max_stacks':5,'duration_s':10,'logic':'Stack / refresh / explode must be implemented in code'},
 {'id':'slow','class':'mage','name_de':'Verlangsamung','textures':[p('snow_speck'),p('ice_chip'),f('ice_burst')], 'max_stacks':1,'duration_s':None,'logic':'Strongest slow overrides weaker slow'},
 {'id':'charge','class':'mage','name_de':'Ladung','textures':[p('electric_spark'),p('orbital_dots'),f('lightning_loop')], 'max_stacks':5,'duration_s':8,'logic':'Spend charges on Thunder Strike; handle damage and chain targets in code'},
 {'id':'bulwark_stance','class':'warrior','name_de':'Bollwerk-Haltung','textures':[p('shield_glint'),f('shield_shimmer_loop')], 'max_stacks':1,'duration_s':None,'logic':'Threat and damage reduction are gameplay logic'},
 {'id':'revenge_proc','class':'warrior','name_de':'Rache / Vergeltung-Proc','textures':[p('spark_sharp'),p('shield_glint'),f('arcane_pulse_loop')], 'max_stacks':1,'duration_s':5,'logic':'After dodge/parry/block; show proc glow in UI via HUD system'},
 {'id':'frenzy','class':'warrior','name_de':'Raserei','textures':[p('wind_swoosh'),p('orbital_dots'),f('frenzy_aura_loop')], 'max_stacks':5,'duration_s':10,'logic':'Each 30 rage spent yields a stack; +3% haste per stack'},
 {'id':'bloodlust','class':'warrior','name_de':'Blutrausch','textures':[p('impact_star'),f('frenzy_aura_loop')], 'max_stacks':1,'duration_s':8,'logic':'At 5 Frenzy stacks: free rage spend for 8 s, then remove stacks'},
 {'id':'deep_wound','class':'warrior','name_de':'Tiefe Wunde','textures':[p('blood_drop'),p('blood_spray'),f('blood_spray')], 'max_stacks':3,'duration_s':12,'logic':'Stacking bleed DoT, damage applies in code'}
]
with (ROOT/'docs/status_vfx_manifest.json').open('w',encoding='utf-8') as f:
    json.dump({'statuses':STATUS_EFFECTS},f,indent=2,ensure_ascii=False)

with (ROOT/'docs/ability_vfx_manifest.json').open('w',encoding='utf-8') as f:
    json.dump({'schema_version':'1.0',
    'usage':'Shared VFX texture recipes; game code must implement mechanics, animation, movement, spawning and tinting.',
    'tint_rule':'Tint all particle/flipbook/decal assets at runtime. Noise assets are opaque grayscale.',
    'source':'Mage (28) and Warrior (32) icon manifests supplied in previous WoM packs.',
    'abilities':abilities},f,indent=2,ensure_ascii=False)
with (ROOT/'docs/ability_vfx_manifest.csv').open('w',encoding='utf-8',newline='') as f:
    w=csv.writer(f);w.writerow(['class','specialization','ability_id','ability_name_de','base_ability_de','ui_icon_path','cast_textures','projectile_textures','impact_textures','persistent_textures','ground_textures','noise_textures','notes_de'])
    for a in abilities:
        w.writerow([a['class'],a['specialization'],a['ability_id'],a['ability_name_de'],a['base_ability_de'],a['ui_icon_path'],
           ';'.join(a['cast']),';'.join(a['projectile']),';'.join(a['impact']),';'.join(a['persistent']),';'.join(a['ground']),';'.join(a['noise']),';'.join(a['implementation_notes_de'])])
with (ROOT/'docs/texture_index.json').open('w',encoding='utf-8') as f:json.dump({'generated_texture_count':len(INDEX),'textures':INDEX},f,indent=2,ensure_ascii=False)

# Previews: visualized composited over charcoal, leave delivered game assets transparent.
try: font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',18)
except OSError: font=ImageFont.load_default()
try: titlefont=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',28)
except OSError: titlefont=font

def checker_preview(src, count=36, ncol=6,box_size=186,title=''):
    rows=math.ceil(count/ncol)
    out=Image.new('RGB',(ncol*box_size,75+rows*box_size),(16,20,27))
    draw=ImageDraw.Draw(out);draw.text((20,17),title,fill=(230,217,185),font=titlefont)
    for i,path in enumerate(src[:count]):
        g=Image.open(path).convert('RGBA')
        if 'flipbooks' in path.parts:
            # mid-sequence frame shows the actual impact, not an intentionally empty first frame
            index=7
            g=g.crop(((index%4)*128,(index//4)*128,(index%4+1)*128,(index//4+1)*128))
        # show non-black transparent images over charcoal (#31383c)
        thumb=g.copy();thumb.thumbnail((128,128),Image.Resampling.LANCZOS)
        xx=(i%ncol)*box_size;yy=75+(i//ncol)*box_size
        back=Image.new('RGBA',(146,138),(31,38,47,255))
        back.alpha_composite(thumb,((146-thumb.width)//2,(138-thumb.height)//2))
        out.paste(back.convert('RGB'),(xx+20,yy))
        txt=path.stem.replace('_4x4_','_')
        if len(txt)>20: txt=txt[:20]+'…'
        draw.text((xx+8,yy+147),txt,fill=(220,217,209),font=font)
    return out

parts=list(sorted(ART['particles'].glob('*.png')))
flips=list(sorted(ART['flipbooks'].glob('*.png')))
decs=list(sorted(ART['decals'].glob('*.png')))
checker_preview(parts,len(parts),6,186,'Particle Shapes · Grayscale RGBA').save(ROOT/'previews/particles_overview.png')
checker_preview(flips,len(flips),5,220,'Animated Flipbooks · frame 08 / 16').save(ROOT/'previews/flipbooks_overview.png')
checker_preview(decs,len(decs),5,220,'Ground Decals · centered top view').save(ROOT/'previews/ground_decals_overview.png')

# Actual 48x48 preview, on approved dark UI slot-like tiles; for testing reading at HUD scale
sample_names=['glow_core','ice_shard','lightning_branch','flame_tongue','shield_glint','slash_arc','impact_star','chain_link','blood_spray','wind_swoosh','dust_puff','spark_sharp']
s=48;gap=8
out=Image.new('RGB',(12*(s+gap)+gap, 128),(16,19,23))
drw=ImageDraw.Draw(out);drw.text((9,6),'48 px scale check · no baked-in slot frame',fill=(235,224,192),font=font)
for i,name in enumerate(sample_names):
    tex=Image.open(ART['particles']/f'{name}.png').convert('RGBA').resize((48,48),Image.Resampling.LANCZOS)
    x0=gap+i*(s+gap);y0=40
    b=Image.new('RGBA',(48,48),(29,32,36,255));b.alpha_composite(tex)
    out.paste(b.convert('RGB'),(x0,y0))
    drw.text((x0,100),name[:7],fill=(220,218,204),font=ImageFont.load_default())
out.save(ROOT/'previews/particles_at_48px.png')

# QA invariants
issues=[];files=[r['path'] for r in INDEX]
for r in INDEX:
    im=Image.open(ROOT/r['path'])
    ar=np.asarray(im.convert('RGBA'))
    if im.mode!='RGBA':issues.append(f"not RGBA {r['path']}")
    if not im.info.get('icc_profile'): issues.append(f"missing sRGB ICC {r['path']}")
    if not np.array_equal(ar[:,:,0],ar[:,:,1]) or not np.array_equal(ar[:,:,1],ar[:,:,2]):issues.append(f"not grayscale {r['path']}")
    if r['category']=='noise':
        if not np.all(ar[:,:,3]==255):issues.append(f"noise alpha not opaque {r['path']}")
        if not np.array_equal(ar[0,:,:3],ar[-1,:,:3]) or not np.array_equal(ar[:,0,:3],ar[:,-1,:3]):
            issues.append(f"noise seam mismatch {r['path']}")
    else:
        if np.any(ar[:3,:,3]) or np.any(ar[-3:,:,3]) or np.any(ar[:,:3,3]) or np.any(ar[:,-3:,3]):issues.append(f"nonzero exterior margin {r['path']}")
        if r['category']=='flipbook':
            alpha=ar[:,:,3]
            for cx in range(4):
                for cy in range(4):
                    patch=alpha[cy*128:(cy+1)*128,cx*128:(cx+1)*128]
                    if np.any(patch[:4,:]) or np.any(patch[-4:,:]) or np.any(patch[:,:4]) or np.any(patch[:,-4:]):issues.append(f"sprite bleed {r['path']} {cy},{cx}")
            if r['loop']:
                # identical first/last for strict seamless cycle
                if not np.array_equal(ar[0:128,0:128],ar[384:512,384:512]):
                    issues.append(f"loop seam frame mismatch {r['path']}")
for a in abilities:
    for category in ('cast','projectile','impact','persistent','ground','noise'):
        for tex in a[category]:
            if tex not in files:issues.append(f"recipe missing {a['ability_id']} {tex}")
report={'assets':len(INDEX),'by_category':dict(Counter(r['category'] for r in INDEX)),
        'abilities_mapped':len(abilities), 'mage':sum(a['class']=='mage' for a in abilities),
        'warrior':sum(a['class']=='warrior' for a in abilities),
        'all_rgba_srgb_gray':not issues,'issues':issues}
with (ROOT/'docs/validation_report.json').open('w',encoding='utf-8') as f:json.dump(report,f,ensure_ascii=False,indent=2)
print('REPORT',json.dumps(report,ensure_ascii=False))
if issues:raise SystemExit('Validation failed')
