#!/usr/bin/env python3
# ==============================================================================
#  md_to_odt Toolkit - MathML Compatibility Patch Utility
#  Copyright (c) 2026 Ernest Liou. All Rights Reserved.
#  Co-created by Ernest Liou & AI Assistant (Google DeepMind Antigravity)
#  Licensed under the MIT License.
# ==============================================================================

import os
import sys
import zipfile
import xml.etree.ElementTree as ET
import time
import shutil

# Register namespaces to preserve prefixes
ET.register_namespace('office', 'urn:oasis:names:tc:opendocument:xmlns:office:1.0')
ET.register_namespace('xlink', 'http://www.w3.org/1999/xlink')
ET.register_namespace('config', 'urn:oasis:names:tc:opendocument:xmlns:config:1.0')
ET.register_namespace('ooo', 'http://openoffice.org/2004/office')
ET.register_namespace('', 'http://www.w3.org/1998/Math/MathML')

def map_math_char(c):
    o = ord(c)
    # 1. Bold Uppercase: 1D400 - 1D419 -> A-Z (65-90)
    if 0x1D400 <= o <= 0x1D419:
        return chr(o - 0x1D400 + 65), "bold"
    # 2. Bold Lowercase: 1D41A - 1D433 -> a-z (97-122)
    if 0x1D41A <= o <= 0x1D433:
        return chr(o - 0x1D41A + 97), "bold"
    # 3. Italic Uppercase: 1D434 - 1D44D -> A-Z
    if 0x1D434 <= o <= 0x1D44D:
        return chr(o - 0x1D434 + 65), "italic"
    # 4. Italic Lowercase: 1D44E - 1D467 -> a-z
    if 0x1D44E <= o <= 0x1D467:
        return chr(o - 0x1D44E + 97), "italic"
    # 5. Bold Italic Uppercase: 1D468 - 1D481 -> A-Z (Map to bold for LibreOffice MathML)
    if 0x1D468 <= o <= 0x1D481:
        return chr(o - 0x1D468 + 65), "bold"
    # 6. Bold Italic Lowercase: 1D482 - 1D49B -> a-z (Map to bold for LibreOffice MathML)
    if 0x1D482 <= o <= 0x1D49B:
        return chr(o - 0x1D482 + 97), "bold"
    # 7. Script Uppercase: 1D49C - 1D4B5 -> A-Z
    if 0x1D49C <= o <= 0x1D4B5:
        return chr(o - 0x1D49C + 65), "italic"
    # 8. Script Lowercase: 1D4B6 - 1D4CF -> a-z
    if 0x1D4B6 <= o <= 0x1D4CF:
        return chr(o - 0x1D4B6 + 97), "italic"
    # 9. Bold Script Uppercase: 1D4D0 - 1D4E9 -> A-Z
    if 0x1D4D0 <= o <= 0x1D4E9:
        return chr(o - 0x1D4D0 + 65), "bold"
    # 10. Bold Script Lowercase: 1D4EA - 1D503 -> a-z
    if 0x1D4EA <= o <= 0x1D503:
        return chr(o - 0x1D4EA + 97), "bold"
    # 11. Fraktur Uppercase: 1D504 - 1D51D -> A-Z
    if 0x1D504 <= o <= 0x1D51D:
        return chr(o - 0x1D504 + 65), "italic"
    # 12. Fraktur Lowercase: 1D51E - 1D537 -> a-z
    if 0x1D51E <= o <= 0x1D537:
        return chr(o - 0x1D51E + 97), "italic"
    # 13. Double-struck Uppercase: 1D538 - 1D551 -> A-Z
    if 0x1D538 <= o <= 0x1D551:
        return chr(o - 0x1D538 + 65), "bold"
    # 14. Double-struck Lowercase: 1D552 - 1D56B -> a-z
    if 0x1D552 <= o <= 0x1D56B:
        return chr(o - 0x1D552 + 97), "bold"
    
    # 15. Bold Digits: 1D7CE - 1D7D7 -> 0-9
    if 0x1D7CE <= o <= 0x1D7D7:
        return chr(o - 0x1D7CE + 48), "bold"
    # 16. Double-struck Digits: 1D7D8 - 1D7E1 -> 0-9
    if 0x1D7D8 <= o <= 0x1D7E1:
        return chr(o - 0x1D7D8 + 48), "bold"
    # 17. Sans-serif Digits: 1D7E2 - 1D7EB -> 0-9
    if 0x1D7E2 <= o <= 0x1D7EB:
        return chr(o - 0x1D7E2 + 48), "normal"
    # 18. Sans-serif Bold Digits: 1D7EC - 1D7F5 -> 0-9
    if 0x1D7EC <= o <= 0x1D7F5:
        return chr(o - 0x1D7EC + 48), "bold"
    # 19. Monospace Digits: 1D7F6 - 1D7FF -> 0-9
    if 0x1D7F6 <= o <= 0x1D7FF:
        return chr(o - 0x1D7F6 + 48), "normal"

    # Special letters in script / double-struck gaps
    if o == 0x2130: return "E", "italic"
    if o == 0x211B: return "R", "italic"
    if o == 0x210B: return "H", "italic"
    if o == 0x2110: return "I", "italic"
    if o == 0x2112: return "L", "italic"
    if o == 0x2115: return "N", "bold"
    if o == 0x211D: return "R", "bold"
    if o == 0x2124: return "Z", "bold"
    if o == 0x2102: return "C", "bold"
    if o == 0x211A: return "Q", "bold"
    
    return c, None

# Problematic leading/trailing/isolated operators in StarMath that lack operands
OP_SET = {
    '+', '-', '−', '±', '∓',
    '>', '<', '≥', '≤', '>=', '<=', '≠', '=', '≈', '∼', '~',
    '×', '*', '·', '⋅', '/',
    '|', '∥', '∣', '∤',
    '∪', '∩', '∈', '∉', '⊂', '⊆', '⊃', '⊇', '⇒', '→', '↔', '↦',
    '∑', '∏', '∫'
}

def clean_mathml_tree(root):
    file_modified = False
    
    # 1. Remove unsupported mspace tags that cause ¿ in LibreOffice
    to_remove = []
    for parent in root.iter():
        for child in list(parent):
            if child.tag.endswith('mspace'):
                to_remove.append((parent, child))
    for parent, child in to_remove:
        parent.remove(child)
        file_modified = True

    # 2. Merge multi-column mtable cells into single mtd per row to prevent column separator ¿ bugs
    for mtr in root.iter():
        if mtr.tag.endswith('mtr'):
            mtds = [c for c in list(mtr) if c.tag.endswith('mtd')]
            if len(mtds) > 1:
                merged_children = []
                for mtd in mtds:
                    merged_children.extend(list(mtd))
                    mtr.remove(mtd)
                new_mtd = ET.SubElement(mtr, mtds[0].tag)
                new_mtd.extend(merged_children)
                file_modified = True

    # 3. Sanitize superscripts and subscripts (msup, msub, msubsup)
    # - Empty base (e.g. ^{\ast\ast\ast} p < 0.001 -> convert msup to mtext directly)
    # - Asterisk operators in sup/sub (e.g. 0.001^{***})
    # - Operator base (e.g. \|x\|^2 -> convert operator base to mtext)
    for grand in root.iter():
        for idx, child in enumerate(list(grand)):
            tag = child.tag.split('}')[-1]
            if tag in ('msup', 'msubsup') and len(child) >= 2:
                base = child[0]
                base_text = (base.text or '').strip()
                # Check if base is completely empty
                if not base_text and len(base) == 0:
                    sup = child[-1]
                    sup_text = ''.join(sup.itertext())
                    new_elem = ET.Element('{http://www.w3.org/1998/Math/MathML}mtext')
                    new_elem.text = sup_text
                    grand.remove(child)
                    grand.insert(idx, new_elem)
                    file_modified = True
                else:
                    # Sanitize any asterisks in superscript to mtext
                    sup = child[-1]
                    for elem in sup.iter():
                        elem_tag = elem.tag.split('}')[-1]
                        if elem_tag in ('mo', 'mi') and elem.text and '*' in elem.text:
                            elem.tag = elem.tag.replace(elem_tag, 'mtext')
                            file_modified = True
                    # If base is an operator delimiter (like ∥ or |), convert base to mtext
                    base_tag = base.tag.split('}')[-1]
                    if base_tag == 'mo' and base.text and base.text.strip() in ('∥', '|', '∣'):
                        base.tag = base.tag.replace('mo', 'mtext')
                        file_modified = True

    # 4. Convert all standalone vertical bars / norms (| and ∥) to mtext
    for elem in root.iter():
        elem_tag = elem.tag.split('}')[-1]
        if elem_tag == 'mo' and elem.text and elem.text.strip() in ('|', '∥', '∣'):
            elem.tag = elem.tag.replace('mo', 'mtext')
            file_modified = True

    # 5. Convert standalone braces { and } to mtext to prevent StarMath grouping bugs
    for elem in root.iter():
        elem_tag = elem.tag.split('}')[-1]
        if elem_tag == 'mo' and elem.text and elem.text.strip() in ('{', '}'):
            elem.tag = elem.tag.replace('mo', 'mtext')
            file_modified = True

    # 6. Sanitize standalone slash operators (<mo>/</mo>) into <mtext>/</mtext>
    for parent in root.iter():
        tag = parent.tag.split('}')[-1]
        if tag != 'mfrac':
            for child in list(parent):
                child_tag = child.tag.split('}')[-1]
                if child_tag == 'mo' and child.text and child.text.strip() == '/':
                    child.tag = child.tag.replace('mo', 'mtext')
                    file_modified = True

    # 6b. Sanitize mfrac with long text in numerator/denominator into inline slash (prevents table overflow)
    for grand in root.iter():
        for idx, child in enumerate(list(grand)):
            if child.tag.endswith('mfrac') and len(child) >= 2:
                num = child[0]
                den = child[1]
                num_text = ''.join(num.itertext()).strip()
                den_text = ''.join(den.itertext()).strip()
                if len(num_text) > 12 or len(den_text) > 12:
                    new_mrow = ET.Element('{http://www.w3.org/1998/Math/MathML}mrow')
                    if len(list(num)) > 0:
                        new_mrow.extend(list(num))
                    else:
                        t_elem = ET.Element('{http://www.w3.org/1998/Math/MathML}mtext')
                        t_elem.text = num_text
                        new_mrow.append(t_elem)
                    slash_mo = ET.Element('{http://www.w3.org/1998/Math/MathML}mo')
                    slash_mo.text = '/'
                    new_mrow.append(slash_mo)
                    if len(list(den)) > 0:
                        new_mrow.extend(list(den))
                    else:
                        t_elem = ET.Element('{http://www.w3.org/1998/Math/MathML}mtext')
                        t_elem.text = den_text
                        new_mrow.append(t_elem)
                    grand.remove(child)
                    grand.insert(idx, new_mrow)
                    file_modified = True

    # 7. Sanitize single-child formulas with solitary operators (e.g. <math><mi>×</mi></math>)
    top_children = list(root)
    if len(top_children) == 1:
        c = top_children[0]
        c_tag = c.tag.split('}')[-1]
        if c_tag in ('mo', 'mi') and c.text and c.text.strip() in OP_SET:
            c.tag = c.tag.replace(c_tag, 'mtext')
            file_modified = True
        elif c_tag == 'mrow' and len(c) == 1:
            gc = c[0]
            gc_tag = gc.tag.split('}')[-1]
            if gc_tag in ('mo', 'mi') and gc.text and gc.text.strip() in OP_SET:
                gc.tag = gc.tag.replace(gc_tag, 'mtext')
                file_modified = True

    # 8. Sanitize leading / trailing operators in math, mrow, mtd
    for parent in root.iter():
        tag = parent.tag.split('}')[-1]
        if tag in ('math', 'mrow', 'mtd'):
            children = list(parent)
            if children:
                first = children[0]
                first_tag = first.tag.split('}')[-1]
                if first_tag in ('mo', 'mi') and first.text and first.text.strip() in OP_SET:
                    first.tag = first.tag.replace(first_tag, 'mtext')
                    file_modified = True
                if len(children) > 1:
                    last = children[-1]
                    last_tag = last.tag.split('}')[-1]
                    if last_tag in ('mo', 'mi') and last.text and last.text.strip() in OP_SET:
                        last.tag = last.tag.replace(last_tag, 'mtext')
                        file_modified = True

    # 9. Normalize mathvariant, map math unicode alphanumerics & bold digits
    for elem in root.iter():
        mv = elem.get('mathvariant')
        if mv and mv not in ('bold', 'italic', 'normal'):
            if 'bold' in mv or 'double-struck' in mv:
                elem.set('mathvariant', 'bold')
            else:
                elem.set('mathvariant', 'italic')
            file_modified = True

        tag_name = elem.tag.split('}')[-1]
        if tag_name in ('mi', 'mn') and elem.text:
            original_text = elem.text
            new_chars = []
            last_variant = None
            
            for char in original_text:
                mapped_char, variant = map_math_char(char)
                new_chars.append(mapped_char)
                if variant:
                    last_variant = variant
            
            new_text = "".join(new_chars)
            if new_text != original_text:
                elem.text = new_text
                if last_variant:
                    elem.set("mathvariant", last_variant)
                file_modified = True

    return file_modified

def patch_mathml_in_odt(odt_path):
    if not os.path.exists(odt_path):
        print(f"Error: file not found: {odt_path}")
        return
    
    abs_path = os.path.abspath(odt_path)
    temp_path = abs_path + ".tmp_mathml"
    
    patched_count = 0
    modified = False
    
    try:
        with zipfile.ZipFile(abs_path, 'r') as zin:
            # Find all content.xml in Formula-* folders
            formula_contents = []
            for info in zin.infolist():
                parts = info.filename.split('/')
                if len(parts) == 2 and parts[0].startswith("Formula-") and parts[1] == "content.xml":
                    formula_contents.append(info.filename)
            
            if not formula_contents:
                print("No formula contents found to patch.")
                return
                
            print(f"Found {len(formula_contents)} formula content files.")
            
            with zipfile.ZipFile(temp_path, 'w', zipfile.ZIP_DEFLATED) as zout:
                for item in zin.infolist():
                    filename = item.filename
                    
                    if filename in formula_contents:
                        xml_data = zin.read(filename)
                        root = ET.fromstring(xml_data)
                        
                        file_modified = clean_mathml_tree(root)
                        if file_modified:
                            new_xml_data = ET.tostring(root, encoding='utf-8')
                            zout.writestr(item, new_xml_data)
                            patched_count += 1
                            modified = True
                        else:
                            zout.writestr(item, xml_data)
                    else:
                        zout.writestr(item, zin.read(filename))
                        
        if modified:
            safe_replace_file(temp_path, abs_path)
            print(f"Successfully patched {patched_count} formula MathML contents in {odt_path}!")
        else:
            if os.path.exists(temp_path):
                os.remove(temp_path)
            print("No formulas needed patching.")
            
    except Exception as e:
        if os.path.exists(temp_path):
            try:
                os.remove(temp_path)
            except Exception:
                pass
        print(f"Error patching MathML: {e}")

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

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python patch_odt_mathml.py <path_to_odt>")
        sys.exit(1)
    patch_mathml_in_odt(sys.argv[1])
