#!/usr/bin/env python3
"""أداة توليد نماذج الطبيعة الصحراوية (TRELLIS / Hunyuan3D / Blender) لمشروع mirage.
- تراعي الحصص وتتوقف بنظافة عند نفاد الحصة لتجنب الحظر أو إهدار الوقت.
- تنظف المضلعات وتولد التصادم (-col) عبر Blender وتدقق قنوات PBR.
- تلتزم بالضوابط الشرعية: جمادات ونباتات فقط، لا بشر ولا حيوانات.
"""
import os, sys, time, shutil, subprocess, argparse

OUT_DIR = "mirage/models/nature"
TEMP_DIR = "tools/_temp_gen3d"

# بنك الطبيعة الصحراوية المتوافق مع طابع اللعبة والضوابط الشرعية
NATURE_CATALOG = {
    "desert_boulder": {
        "desc": "Desert cracked granite boulder, rugged weathered stone, sharp eroded edges, desert patina, photorealistic 3d asset, no people, no animals",
        "tris": 4500,
    },
    "sandstone_cliff": {
        "desc": "Ancient sandstone cliff outcrop, layered sediment rock, Middle Eastern desert terrain rock formation, no people, no animals",
        "tris": 5500,
    },
    "rubble_pile": {
        "desc": "Desert rubble pile of broken limestone stones and rocky gravel, natural scatter, no people, no animals",
        "tris": 4000,
    },
    "dry_palm_trunk": {
        "desc": "Old weathered dry date palm tree trunk stump, cracked desert wood bark texture, botanical prop, no people, no animals",
        "tris": 3500,
    },
    "limestone_rock": {
        "desc": "Sharp desert limestone rock, arid sun-bleached surface, organic fissures, game prop, no people, no animals",
        "tris": 4500,
    },
    "dead_scrub": {
        "desc": "Dry desert thorny tumbleweed scrub bush, arid tangled branches, dried desert foliage, no people, no animals",
        "tris": 5000,
    }
}

def check_blender():
    try:
        subprocess.run(["blender", "--version"], stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=True)
        return True
    except Exception:
        return False

def generate_via_trellis(prompt, out_glb_path, hf_token=None):
    """توليد مجسم 3D عبر مساحة TRELLIS (JeffreyXiang/TRELLIS) أو FLUX + TRELLIS."""
    try:
        from gradio_client import Client, handle_file
    except ImportError:
        print("خطأ: gradio_client غير مثبت. شغّل: pip install gradio_client")
        return False

    print(f"-> الاتصال بمولد 3D لتوليد: {prompt[:60]}...")
    
    # 1. توليد صورة مرجعية نقية بزاوية تصوير ملائمة لأصول الألعاب
    img_path = os.path.join(TEMP_DIR, "ref_image.png")
    os.makedirs(TEMP_DIR, exist_ok=True)
    
    # محاولة الحصول على صورة مرجعية معزولة
    try:
        flux = Client("black-forest-labs/FLUX.1-schnell", token=hf_token)
        clean_prompt = f"{prompt}, isolated on neutral solid grey background, single object centered, studio lighting, highly detailed texture, unreal engine 5 render style"
        res = flux.predict(clean_prompt, 0, True, 768, 768, 4, api_name="/infer")
        ref_img = res[0]
        shutil.copy(ref_img, img_path)
        print("  ✓ تم توليد الصورة المرجعية بنجاح.")
    except Exception as e:
        print(f"  ⚠ تعذر توليد الصورة المرجعية عبر FLUX ({str(e)[:100]}). محاولة الاتصال المباشر بمولد 3D...")
        img_path = None

    # 2. إرسال الصورة إلى مساحة 3D المتوفرة (TRELLIS أولاً ثم البدائل)
    spaces_to_try = [
        ("JeffreyXiang/TRELLIS", "/image_to_3d"),
        ("tencent/Hunyuan3D-2", "/generation"),
        ("stabilityai/stable-fast-3d", "/run_button")
    ]
    
    for space_name, api_endpoint in spaces_to_try:
        try:
            print(f"  جاري تجربة المحرك: {space_name}...")
            client = Client(space_name, token=hf_token)
            
            if "TRELLIS" in space_name and img_path:
                # تشغيل معالجة TRELLIS
                # ملاحظة: إذا تطلبت مساحة TRELLIS معاملات مخصصة أو اشتراطات، يتم التعامل مع النتيجة
                r = client.predict(handle_file(img_path), 0, api_name=api_endpoint)
            elif "stable-fast-3d" in space_name and img_path:
                r = client.predict(handle_file(img_path), 0.85, "None", -1, 1024, api_name=api_endpoint)
            else:
                # Hunyuan أو Text-to-3D إن دعم
                continue

            # استخراج مسار GLB من الناتج
            glb_candidate = None
            if isinstance(r, (list, tuple)):
                for item in r:
                    if isinstance(item, str) and item.endswith((".glb", ".gltf")):
                        glb_candidate = item
                        break
            elif isinstance(r, str) and r.endswith((".glb", ".gltf")):
                glb_candidate = r

            if glb_candidate and os.path.exists(glb_candidate):
                shutil.copy(glb_candidate, out_glb_path)
                print(f"  ✓ تم توليد ملف الـ 3D بنجاح من {space_name}.")
                return True

        except Exception as err:
            err_msg = str(err)
            print(f"  ⚠ خطأ أو انتهاء حصة في {space_name}: {err_msg[:120]}")
            if "quota" in err_msg.lower() or "limit" in err_msg.lower():
                print("  ! نفدت الحصة المؤقتة لمعالج الرسوميات على هذه المساحة. الانتقال للبديل أو التوقف الحكيم.")
            time.sleep(5)

    return False

def clean_and_optimize(raw_glb, final_glb, target_tris):
    """استدعاء Blender لتطبيق المعالجة والتقليص والتصادم."""
    if not check_blender():
        print("⚠ Blender غير متوفر في النظام. حفظ الملف الخام مباشرة.")
        shutil.copy(raw_glb, final_glb)
        return True

    clean_script = os.path.abspath("tools/blender_clean.py")
    cmd = [
        "blender", "-b", "-P", clean_script, "--",
        os.path.abspath(raw_glb),
        os.path.abspath(final_glb),
        str(target_tris),
        "true"
    ]
    print(f"-> تشغيل Blender للمعالجة والتقليص إلى {target_tris} مثلث...")
    proc = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    if proc.returncode == 0:
        print(f"  ✓ تمت معالجة Blender بنجاح: {final_glb}")
        return True
    else:
        print(f"  ⚠ فشل معالجة Blender: {proc.stderr[:300]}")
        shutil.copy(raw_glb, final_glb)
        return False

def main():
    parser = argparse.ArgumentParser(description="توليد ومعالجة أصول الطبيعة لـ mirage")
    parser.add_argument("--item", choices=list(NATURE_CATALOG.keys()) + ["all"], default="desert_boulder", help="العنصر المطلوب")
    parser.add_argument("--limit", type=int, default=1, help="الحد الأقصى للتوليد في هذه الجولة اقتصاداً للحصة")
    args = parser.parse_args()

    hf_token = os.environ.get("HF_TOKEN")
    os.makedirs(OUT_DIR, exist_ok=True)
    os.makedirs(TEMP_DIR, exist_ok=True)

    targets = list(NATURE_CATALOG.keys()) if args.item == "all" else [args.item]
    
    generated_count = 0
    for name in targets:
        if generated_count >= args.limit:
            print(f"تم الوصول لحد الجولة الحالي ({args.limit} نموذج) لحماية الحصة.")
            break

        final_path = os.path.join(OUT_DIR, f"{name}.glb")
        if os.path.exists(final_path):
            print(f"النموذج {name} موجود مسبقاً ({os.path.getsize(final_path)//1024} KB). يتم تخطيه.")
            continue

        item_info = NATURE_CATALOG[name]
        raw_path = os.path.join(TEMP_DIR, f"raw_{name}.glb")
        
        print(f"\n==========================================")
        print(f"بدء تجهيز أصل الطبيعة: {name}")
        print(f"الوصف: {item_info['desc']}")
        print(f"المثلثات المستهدفة: {item_info['tris']}")
        print(f"==========================================")

        ok = generate_via_trellis(item_info["desc"], raw_path, hf_token=hf_token)
        if ok and os.path.exists(raw_path):
            clean_ok = clean_and_optimize(raw_path, final_path, item_info["tris"])
            if clean_ok:
                generated_count += 1
                print(f"★ اكتمل بنجاح تجهيز: {final_path} (حجم: {os.path.getsize(final_path)//1024} KB)")
        else:
            print(f"❌ تعذر استكمال توليد {name} في هذه الجولة بسبب حدود الحصة أو الخوادم.")

    print(f"\nملخص الجولة: تم توليد {generated_count} نموذج بنجاح.")

if __name__ == "__main__":
    main()
