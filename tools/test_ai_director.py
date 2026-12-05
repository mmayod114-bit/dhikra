#!/usr/bin/env python3
"""Offline test of ai_director validation with mocked Gemini answers (good, bad, partial). python3 tools/test_ai_director.py"""
import sys,os;sys.path.insert(0,os.path.join(os.path.dirname(__file__),'..','engine'))
import ai_director as A
FW=[(f'w{i}',i*0.4,i*0.4+0.3,i%5==4) for i in range(20)];keys={'heart','sunr','up'}
good={"cards":[[0,4],[5,9],[10,14],[15,19]],"icons":["heart","sunr","bogus",None],"wipe_at":[2]}
v=A.validate(good,FW,keys);assert v and len(v['groups'])==4 and v['icons'][2] is None and v['wipe_at']==[2],v
assert A.validate({"cards":[[0,4],[6,19]],"icons":[None,None]},FW,keys) is None   # gap -> rejected
assert A.validate({"cards":[[0,9],[10,18]],"icons":[None,None]},FW,keys) is None  # not covering all words
short={"cards":[[0,4],[5,5],[6,12],[13,19]],"icons":["heart","up","sunr",None],"wipe_at":[1,2]}
v=A.validate(short,FW,keys);assert v and len(v['groups'])==3 and all(x is None for x in v['icons']),v  # tiny card merged, icons realigned by fallback
A._call=lambda *a,**k:good;os.environ['GEMINI_API_KEY']='x'
assert A.plan(FW,list(keys)) is not None
A._call=lambda *a,**k:(_ for _ in ()).throw(RuntimeError('boom'))
assert A.plan(FW,list(keys)) is None
del os.environ['GEMINI_API_KEY'];assert A.plan(FW,list(keys)) is None
print('ai_director tests ok')
