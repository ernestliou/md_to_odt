#!/usr/bin/env python3
# ==============================================================================
#  md_to_odt Toolkit - Image Autoscaling & Fit Patch Utility
#  Copyright (c) 2026 Ernest Liou. All Rights Reserved.
#  Co-created by Ernest Liou & AI Assistant (Google DeepMind Antigravity)
#  Licensed under the MIT License.
# ==============================================================================

import os
import sys
import zipfile
import re
import xml.etree.ElementTree as ET

# Default max image dimensions in points (pt) for A4 paper with standard margins (2.5cm)
# Printable A4 width: 21.0cm - 5.0cm = 16.0cm ~ 453.5pt -> Limit to 440.0pt (15.52cm)
# Printable A4 max height for image + caption to stay on single page: ~380.0pt (13.40cm)
MAX_IMAGE_WIDTH_PT = 440.0
MAX_IMAGE_HEIGHT_PT = 380.0

def parse_dimension(dim_str):
    if not dim_str:
        return None, None, None
    dim_str = dim_str.strip()
    match = re.match(r"^([0-9.]+)\s*([a-zA-Z%]*)$", dim_str)
    if not match:
        return None, None, None
    val = float(match.group(1))
    unit = match.group(2).lower() or "pt"
    
    # Convert to pt
    if unit == "%":
        pt_val = (val / 100.0) * MAX_IMAGE_WIDTH_PT
    elif unit == "pt":
        pt_val = val
    elif unit == "in":
        pt_val = val * 72.0
    elif unit == "cm":
        pt_val = val * 28.3464567
    elif unit == "mm":
        pt_val = val * 2.83464567
    elif unit == "px":
        pt_val = val * 0.75  # assuming 96 dpi (72/96 = 0.75)
    else:
        pt_val = val
    return val, unit, pt_val

def format_dimension(pt_val, original_unit):
    if original_unit == "%" or not original_unit:
        return f"{pt_val:.1f}pt"
    elif original_unit == "pt":
        return f"{pt_val:.1f}pt"
    elif original_unit == "in":
        return f"{pt_val / 72.0:.2f}in"
    elif original_unit == "cm":
        return f"{pt_val / 28.3464567:.2f}cm"
    elif original_unit == "mm":
        return f"{pt_val / 2.83464567:.1f}mm"
    elif original_unit == "px":
        return f"{pt_val / 0.75:.1f}px"
    else:
        return f"{pt_val:.1f}pt"

import time
import shutil

def safe_replace_file(src, dst, max_retries=10, delay=0.3):
    for attempt in range(max_retries):
        try:
            if os.path.exists(dst):
                os.replace(src, dst)
            else:
                shutil.move(src, dst)
            return True
        except (PermissionError, OSError):
            if attempt < max_retries - 1:
                time.sleep(delay)
            else:
                raise

def patch_odt_image_size(odt_path, max_width_pt=MAX_IMAGE_WIDTH_PT, max_height_pt=MAX_IMAGE_HEIGHT_PT):
    if not os.path.exists(odt_path):
        print(f"Error: File not found: {odt_path}")
        sys.exit(1)
        
    abs_path = os.path.abspath(odt_path)
    temp_path = abs_path + ".tmp_imgsize"
    
    ET.register_namespace('office', 'urn:oasis:names:tc:opendocument:xmlns:office:1.0')
    ET.register_namespace('text', 'urn:oasis:names:tc:opendocument:xmlns:text:1.0')
    ET.register_namespace('style', 'urn:oasis:names:tc:opendocument:xmlns:style:1.0')
    ET.register_namespace('draw', 'urn:oasis:names:tc:opendocument:xmlns:drawing:1.0')
    ET.register_namespace('svg', 'urn:oasis:names:tc:opendocument:xmlns:svg-compatible:1.0')
    ET.register_namespace('xlink', 'http://www.w3.org/1999/xlink')
    
    draw_ns = 'urn:oasis:names:tc:opendocument:xmlns:drawing:1.0'
    svg_ns = 'urn:oasis:names:tc:opendocument:xmlns:svg-compatible:1.0'
    style_ns = 'urn:oasis:names:tc:opendocument:xmlns:style:1.0'
    
    svg_width_tag = f"{{{svg_ns}}}width"
    svg_height_tag = f"{{{svg_ns}}}height"
    
    patched_count = 0
    
    try:
        with zipfile.ZipFile(abs_path, 'r') as zin:
            with zipfile.ZipFile(temp_path, 'w', zipfile.ZIP_DEFLATED) as zout:
                for item in zin.infolist():
                    if item.filename == "content.xml":
                        xml_data = zin.read(item.filename)
                        root = ET.fromstring(xml_data)
                        
                        modified = False
                        for frame in root.iter(f"{{{draw_ns}}}frame"):
                            # Check if frame contains an image child (exclude formula objects)
                            has_image = any(child.tag == f"{{{draw_ns}}}image" for child in frame)
                            if not has_image:
                                continue
                                
                            w_str = frame.attrib.get(svg_width_tag)
                            h_str = frame.attrib.get(svg_height_tag)
                            
                            w_val, w_unit, w_pt = parse_dimension(w_str)
                            h_val, h_unit, h_pt = parse_dimension(h_str)
                            
                            if w_pt and h_pt:
                                scale_w = max_width_pt / w_pt if w_pt > max_width_pt else 1.0
                                scale_h = max_height_pt / h_pt if h_pt > max_height_pt else 1.0
                                scale_ratio = min(scale_w, scale_h)
                                
                                if scale_ratio < 1.0:
                                    new_w_pt = w_pt * scale_ratio
                                    new_h_pt = h_pt * scale_ratio
                                    frame.set(svg_width_tag, format_dimension(new_w_pt, w_unit))
                                    frame.set(svg_height_tag, format_dimension(new_h_pt, h_unit))
                                    modified = True
                                    patched_count += 1
                            elif w_pt and w_pt > max_width_pt:
                                new_w_pt = max_width_pt
                                frame.set(svg_width_tag, format_dimension(new_w_pt, w_unit))
                                modified = True
                                patched_count += 1
                                    
                        if modified:
                            zout.writestr(item, ET.tostring(root, encoding='utf-8'))
                        else:
                            zout.writestr(item, xml_data)
                    else:
                        zout.writestr(item, zin.read(item.filename))
                        
        if patched_count > 0:
            safe_replace_file(temp_path, abs_path)
            print(f"[SUCCESS] Scaled {patched_count} oversized image(s) to safe page bounds (max W={max_width_pt}pt, max H={max_height_pt}pt) in {odt_path}!")
        else:
            if os.path.exists(temp_path):
                os.remove(temp_path)
            print("[INFO] All images are within safe page bounds.")
            
    except Exception as e:
        if os.path.exists(temp_path):
            try:
                os.remove(temp_path)
            except Exception:
                pass
        print(f"[ERROR] Error patching ODT image sizes: {e}")
        sys.exit(1)

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python patch_odt_image_size.py <path_to_odt> [max_width_pt] [max_height_pt]")
        sys.exit(1)
    max_w = float(sys.argv[2]) if len(sys.argv) > 2 else MAX_IMAGE_WIDTH_PT
    max_h = float(sys.argv[3]) if len(sys.argv) > 3 else MAX_IMAGE_HEIGHT_PT
    patch_odt_image_size(sys.argv[1], max_w, max_h)

