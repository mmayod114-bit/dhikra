import re
def patch(s,var,trn):
    def rep(a,b):
        nonlocal s
        assert s.count(a)==1,(a[:60],s.count(a)); s=s.replace(a,b)
    mt=re.search(r"d=\(([^)]*)\)%5",s);dform=mt.group(1)
    mr=re.search(r"for j_,k_ in enumerate\((range\(.*?\))\):",s);tr=mr.group(1)
    s=s.replace("range(2,len(tm),2)",tr)
    rep('for i_ in range(len(tm)): ins+=["-i",f"fx/{FX[i_]}.wav"]',
        f'import fxmix;fxmix.render(fxmix.plan(cards,tm,T,{var},lambda i:({dform}),list({tr}),"{trn}"),T,"fx_mix.wav");ins+=["-i","fx_mix.wav"]')
    rep("base=L+3+len(tm)","base=L+3+1")
    rep('for i,(a,bb) in enumerate(tm): fc.append(f"[{L+3+i}:a]adelay={int(max(a-0.05,0)*1000)}:all=1[wd{i}]")','fc.append(f"[{L+3}:a]anull[wd0]")')
    rep('"".join(f"[wd{i}]" for i in range(N))','"[wd0]"')
    rep("amix=inputs={N+2+len(XL)}","amix=inputs={3+len(XL)}")
    if var>=10:  # CLEAN mode: voice stays clear, effects are ducked under speech
        rep('apad=whole_dur={T}[va]"','apad=whole_dur={T}[va0];[va0]asplit=2[va][vsc]"')
        rep('fc.append(f"[{L+3}:a]anull[wd0]")','fc.append(f"[{L+3}:a][vsc]sidechaincompress=threshold=0.015:ratio=12:attack=4:release=300:makeup=1[wd0]")')
    return s
