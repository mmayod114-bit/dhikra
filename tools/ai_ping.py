#!/usr/bin/env python3
"""Checks the Gemini key + a tiny director plan (runs on GitHub: workflow ai_ping)."""
import sys,os;sys.path.insert(0,os.path.join(os.path.dirname(__file__),'..','engine'))
import ai_director as A
print('key present:',bool(os.environ.get('GEMINI_API_KEY')))
txt="لما ترى فتاة يتحرش بها ، أنك تتدخل وتمنع الظالم من ظلمه . قال النبي صلى الله عليه وسلم انصر أخاك ظالما أو مظلوما".split()
FW=[(w,0.1+i*0.38,0.1+i*0.38+0.3,i in(5,12)) for i,w in enumerate(txt)]
keys=['L_shield','L_hand_helping','L_handshake','L_scale','L_hourglass','L_book_open','L_heart','L_door_open']
print('models to try:',A._models(os.environ.get('GEMINI_API_KEY','')) if os.environ.get('GEMINI_API_KEY') else None)
print('PLAN:',A.plan(FW,keys))
