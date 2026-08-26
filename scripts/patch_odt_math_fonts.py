#!/usr/bin/env python3
# ==============================================================================
#  md_to_odt Toolkit - Cambria Math Font Patch Utility
#  Copyright (c) 2026 Ernest Liou. All Rights Reserved.
#  Co-created by Ernest Liou & AI Assistant (Google DeepMind Antigravity)
#  Licensed under the MIT License.
# ==============================================================================

import os
import sys
import zipfile
import xml.etree.ElementTree as ET

def patch_odt_math_fonts(odt_path):
    if not os.path.exists(odt_path):
        print(f"Error: File not found: {odt_path}")
        sys.exit(1)
        
    abs_odt_path = os.path.abspath(odt_path)
    temp_file = abs_odt_path + ".tmp"
    
    # Register namespaces to preserve prefix names
    ET.register_namespace('office', 'urn:oasis:names:tc:opendocument:xmlns:office:1.0')
    ET.register_namespace('xlink', 'http://www.w3.org/1999/xlink')
    ET.register_namespace('config', 'urn:oasis:names:tc:opendocument:xmlns:config:1.0')
    ET.register_namespace('ooo', 'http://openoffice.org/2004/office')
    
    config_ns = "urn:oasis:names:tc:opendocument:xmlns:config:1.0"
    config_item_tag = f"{{{config_ns}}}config-item"
    
    fonts = [
        "FontNameVariables",
        "FontNameFunctions",
        "FontNameNumbers",
        "FontNameText",
        "FontNameSerif",
        "FontNameSans",
        "FontNameFixed"
    ]
    
    patched_count = 0
    
    try:
        with zipfile.ZipFile(abs_odt_path, 'r') as zin:
            # Find all formula directories
            formula_dirs = set()
            for info in zin.infolist():
                parts = info.filename.split('/')
                if len(parts) > 1 and parts[0].startswith("Formula-"):
                    formula_dirs.add(parts[0])
            
            if not formula_dirs:
                print("No Formula-* directories found in ODT file. No equations patched.")
                return
                
            print(f"Found {len(formula_dirs)} formula folders.")
            
            # Open temp zip for writing, preserving file order and compression
            with zipfile.ZipFile(temp_file, 'w', zipfile.ZIP_DEFLATED) as zout:
                patched_files = set()
                
                # Copy and patch existing files
                for item in zin.infolist():
                    filename = item.filename
                    
                    is_formula_settings = False
                    for f_dir in formula_dirs:
                        if filename == f"{f_dir}/settings.xml":
                            is_formula_settings = True
                            break
                            
                    if is_formula_settings:
                        # Load and patch settings.xml
                        xml_data = zin.read(filename)
                        root_xml = ET.fromstring(xml_data)
                        
                        config_set = None
                        for child in root_xml.findall('.//{{{}}}config-item-set'.format(config_ns)):
                            name_attr = child.get(f"{{{config_ns}}}name")
                            if name_attr == "ooo:configuration-settings":
                                config_set = child
                                break
                                
                        if config_set is not None:
                            # 1. Update/Add FontName properties
                            for font_name in fonts:
                                existing = None
                                for child in config_set.findall(config_item_tag):
                                    child_name = child.get(f"{{{config_ns}}}name")
                                    if child_name == font_name:
                                        existing = child
                                        break
                                        
                                if existing is not None:
                                    existing.text = "Cambria Math"
                                else:
                                    new_item = ET.SubElement(config_set, config_item_tag)
                                    new_item.set(f"{{{config_ns}}}name", font_name)
                                    new_item.set(f"{{{config_ns}}}type", "string")
                                    new_item.text = "Cambria Math"
                                    
                            # 2. Update/Add BaseFontHeight property
                            existing_height = None
                            for child in config_set.findall(config_item_tag):
                                child_name = child.get(f"{{{config_ns}}}name")
                                if child_name == "BaseFontHeight":
                                    existing_height = child
                                    break
                            
                            if existing_height is not None:
                                existing_height.text = "12"
                            else:
                                new_item = ET.SubElement(config_set, config_item_tag)
                                new_item.set(f"{{{config_ns}}}name", "BaseFontHeight")
                                new_item.set(f"{{{config_ns}}}type", "short")
                                new_item.text = "12"
                                
                            # 3. Update/Add IsTextMode property to false
                            existing_textmode = None
                            for child in config_set.findall(config_item_tag):
                                child_name = child.get(f"{{{config_ns}}}name")
                                if child_name == "IsTextMode":
                                    existing_textmode = child
                                    break
                            
                            if existing_textmode is not None:
                                existing_textmode.text = "false"
                            else:
                                new_item = ET.SubElement(config_set, config_item_tag)
                                new_item.set(f"{{{config_ns}}}name", "IsTextMode")
                                new_item.set(f"{{{config_ns}}}type", "boolean")
                                new_item.text = "false"
                                    
                            # Convert back to XML string
                            new_xml_data = ET.tostring(root_xml, encoding='utf-8')
                            zout.writestr(item, new_xml_data)
                            patched_files.add(filename)
                            patched_count += 1
                        else:
                            zout.writestr(item, xml_data)
                    else:
                        # Copy all other files exactly as they are (preserving type like stored mimetype)
                        zout.writestr(item, zin.read(filename))
                
                # Add settings.xml for formula folders that don't have it
                for f_dir in formula_dirs:
                    settings_filename = f"{f_dir}/settings.xml"
                    if settings_filename not in patched_files and settings_filename not in [info.filename for info in zin.infolist()]:
                        default_xml = (
                            '<?xml version="1.0" encoding="utf-8"?>\n'
                            '<office:document-settings xmlns:office="urn:oasis:names:tc:opendocument:xmlns:office:1.0" '
                            'xmlns:xlink="http://www.w3.org/1999/xlink" '
                            'xmlns:config="urn:oasis:names:tc:opendocument:xmlns:config:1.0" '
                            'xmlns:ooo="http://openoffice.org/2004/office" office:version="1.3">\n'
                            '  <office:settings>\n'
                            '    <config:config-item-set config:name="ooo:configuration-settings">\n'
                            '      <config:config-item config:name="IsTextMode" config:type="boolean">false</config:config-item>\n'
                            '      <config:config-item config:name="BaseFontHeight" config:type="short">12</config:config-item>\n'
                            '      <config:config-item config:name="FontNameVariables" config:type="string">Cambria Math</config:config-item>\n'
                            '      <config:config-item config:name="FontNameFunctions" config:type="string">Cambria Math</config:config-item>\n'
                            '      <config:config-item config:name="FontNameNumbers" config:type="string">Cambria Math</config:config-item>\n'
                            '      <config:config-item config:name="FontNameText" config:type="string">Cambria Math</config:config-item>\n'
                            '      <config:config-item config:name="FontNameSerif" config:type="string">Cambria Math</config:config-item>\n'
                            '    </config:config-item-set>\n'
                            '  </office:settings>\n'
                            '</office:document-settings>'
                        )
                        zout.writestr(settings_filename, default_xml)
                        patched_count += 1
                        
        # Replace original file with patched file
        safe_replace_file(temp_file, abs_odt_path)
        print(f"Successfully patched {patched_count} formula settings to Cambria Math in {odt_path}!")
        
    except Exception as e:
        if os.path.exists(temp_file):
            try:
                os.remove(temp_file)
            except Exception:
                pass
        print(f"Error during patching: {e}")
        sys.exit(1)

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

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python patch_odt_math_fonts.py <path_to_odt>")
        sys.exit(1)
    patch_odt_math_fonts(sys.argv[1])

