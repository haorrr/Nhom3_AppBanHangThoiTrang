#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""
Virtual Try-On - FIXED: token parameter + quota handling
"""

import sys
import json
import os
import time
import shutil

if sys.platform == 'win32':
    import io
    sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')
    sys.stderr = io.TextIOWrapper(sys.stderr.buffer, encoding='utf-8', errors='replace')

from gradio_client import Client, handle_file

HF_TOKEN = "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"

def log(message):
    print(message, file=sys.stderr)

def try_idm_vton(person_path, garment_path):
    """IDM-VTON - Upper body only"""
    try:
        log(f"\n[IDM-VTON] Processing...")
        
        # FIX: token instead of hf_token
        client = Client("yisol/IDM-VTON", token=HF_TOKEN)
        
        result = client.predict(
            dict={"background": handle_file(person_path), "layers": [], "composite": None},
            garm_img=handle_file(garment_path),
            garment_des="fashion garment",
            is_checked=True,
            is_checked_crop=True,
            denoise_steps=30,
            seed=42,
            api_name="/tryon"
        )
        
        if result and isinstance(result, (list, tuple)) and len(result) > 0 and result[0]:
            log(f"[IDM-VTON] ✓ SUCCESS!")
            return result[0]
            
    except Exception as e:
        error_msg = str(e)
        log(f"[IDM-VTON] Failed: {error_msg[:200]}")
        
        # Check if quota error
        if "quota" in error_msg.lower() or "zerogpu" in error_msg.lower():
            log(f"[IDM-VTON] ⚠️ QUOTA EXCEEDED - Try later")
            
    return None

def try_ootd(person_path, garment_path):
    """OOTDiffusion - Upper body"""
    try:
        log(f"\n[OOTDiffusion] Processing...")
        
        # No token needed for public space
        client = Client("levihsu/OOTDiffusion")
        
        result = client.predict(
            vton_img=handle_file(person_path),
            garm_img=handle_file(garment_path),
            n_samples=1,
            n_steps=20,
            image_scale=2.0,
            seed=42,
            api_name="/process_dc"  # Upper body
        )
        
        if result and isinstance(result, (list, tuple)) and len(result) > 0:
            img = result[0]
            if isinstance(img, dict):
                img = img.get('image') or img.get('path')
            if img:
                log(f"[OOTDiffusion] ✓ SUCCESS!")
                return img
                
    except Exception as e:
        error_msg = str(e)
        log(f"[OOTDiffusion] Failed: {error_msg[:200]}")
        
        if "quota" in error_msg.lower() or "zerogpu" in error_msg.lower():
            log(f"[OOTDiffusion] ⚠️ QUOTA EXCEEDED - Try later")
            
    return None

def save_result(result, output_dir):
    """Save result to output directory"""
    try:
        if isinstance(result, dict):
            result = result.get('image') or result.get('path') or result
        
        if not result or not isinstance(result, str):
            return None
        
        if not os.path.exists(result):
            return result  # URL
        
        timestamp = int(time.time())
        ext = os.path.splitext(result)[1] or '.png'
        output_path = os.path.join(output_dir, f"result-{timestamp}{ext}")
        
        shutil.copy2(result, output_path)
        log(f"\n[Save] ✓ Saved: {output_path}")
        
        return output_path
        
    except Exception as e:
        log(f"[Save] Error: {str(e)}")
        return result

def main():
    try:
        if len(sys.argv) < 3:
            raise ValueError("Usage: python virtual_tryon.py <person> <garment>")
        
        person_path = sys.argv[1]
        garment_path = sys.argv[2]
        
        if not os.path.exists(person_path):
            raise FileNotFoundError(f"Person image not found: {person_path}")
        if not os.path.exists(garment_path):
            raise FileNotFoundError(f"Garment image not found: {garment_path}")
        
        output_dir = os.path.dirname(person_path)
        
        log(f"\n{'='*70}")
        log(f"VIRTUAL TRY-ON - FIXED VERSION")
        log(f"{'='*70}")
        log(f"Person: {os.path.basename(person_path)}")
        log(f"Garment: {os.path.basename(garment_path)}")
        log(f"Scope: UPPER BODY (shirts, jackets)")
        log(f"{'='*70}\n")
        
        # Try APIs in order
        apis = [
            ("IDM-VTON", lambda: try_idm_vton(person_path, garment_path)),
            ("OOTDiffusion", lambda: try_ootd(person_path, garment_path)),
        ]
        
        quota_errors = 0
        
        for i, (api_name, api_func) in enumerate(apis, 1):
            log(f"\n[{i}/{len(apis)}] Attempting {api_name}...")
            
            try:
                result = api_func()
                
                if result:
                    final_result = save_result(result, output_dir)
                    
                    log(f"\n{'='*70}")
                    log(f"✓✓✓ SUCCESS with {api_name}!")
                    log(f"{'='*70}\n")
                    
                    response = {
                        "success": True,
                        "result_image": final_result,
                        "message": f"Success with {api_name}!",
                        "api_used": api_name
                    }
                    print(json.dumps(response, ensure_ascii=False))
                    sys.exit(0)
                else:
                    # Check if it was quota error
                    quota_errors += 1
                    
            except Exception as e:
                log(f"[{api_name}] Exception: {str(e)[:200]}")
                if "quota" in str(e).lower():
                    quota_errors += 1
            
            if i < len(apis):
                time.sleep(3)
        
        # All failed - provide helpful message
        log(f"\n{'='*70}")
        log("ALL APIs FAILED")
        log(f"{'='*70}\n")
        
        # Determine failure reason
        if quota_errors >= len(apis):
            message = "❌ HẾT QUOTA! Tất cả APIs đã hết quota hôm nay."
            suggestions = [
                "⏰ Đợi đến 7:00 sáng mai (quota reset)",
                "🌙 Thử vào ban đêm (2-5 AM) - ít người dùng",
                "📧 Hoặc liên hệ để dùng paid API",
                "📸 Dùng screenshots có sẵn cho demo"
            ]
        else:
            message = "⚠️ APIs đang bận hoặc lỗi."
            suggestions = [
                "🔄 Thử lại sau 10-15 phút",
                "🌐 Kiểm tra kết nối internet",
                "📷 Đảm bảo ảnh đúng format (JPG/PNG)"
            ]
        
        for suggestion in suggestions:
            log(suggestion)
        
        response = {
            "success": False,
            "error": "quota_exceeded" if quota_errors >= len(apis) else "apis_unavailable",
            "message": message,
            "suggestions": suggestions,
            "quota_reset_time": "7:00 AM Vietnam time (00:00 UTC)"
        }
        print(json.dumps(response, ensure_ascii=False))
        sys.exit(1)
        
    except Exception as e:
        response = {
            "success": False,
            "error": str(e),
            "message": f"Lỗi: {str(e)}"
        }
        print(json.dumps(response, ensure_ascii=False))
        sys.exit(1)

if __name__ == "__main__":
    main()