#!/usr/bin/env python3
"""
Fix SCons version mismatch in PlatformIO dependencies
This script patches all copies of dependencies.py to require SCons 4.11.1
instead of 4.8.1, which is needed for pioarduino platform 55.03.312-1
"""

import os
import re
from pathlib import Path

def fix_scons_dependencies():
    """Find and fix all PlatformIO dependencies.py files"""
    platformio_dir = Path.home() / ".platformio"
    
    if not platformio_dir.exists():
        print(f"Error: {platformio_dir} does not exist")
        return False
    
    print(f"Searching for dependencies.py in {platformio_dir}")
    
    files_found = 0
    files_patched = 0
    
    for deps_file in platformio_dir.rglob("dependencies.py"):
        files_found += 1
        print(f"\nFound: {deps_file}")
        
        try:
            content = deps_file.read_text()
            original_content = content
            
            # Look for tool-scons version patterns and replace
            # Pattern 1: "tool-scons": "~4.8.x"
            content = re.sub(
                r'"tool-scons":\s*"~4\.8\.\d+"',
                '"tool-scons": "~4.11.1"',
                content
            )
            
            # Pattern 2: "tool-scons": "4.8.x"
            content = re.sub(
                r'"tool-scons":\s*"4\.8\.\d+"',
                '"tool-scons": "4.11.1"',
                content
            )
            
            # Pattern 3: 'tool-scons': '~4.8.x'
            content = re.sub(
                r"'tool-scons':\s*'~4\.8\.\d+'",
                "'tool-scons': '~4.11.1'",
                content
            )
            
            # Pattern 4: 'tool-scons': '4.8.x'
            content = re.sub(
                r"'tool-scons':\s*'4\.8\.\d+'",
                "'tool-scons': '4.11.1'",
                content
            )
            
            if content != original_content:
                deps_file.write_text(content)
                files_patched += 1
                print(f"  ✓ Patched")
            else:
                print(f"  - Already correct or no tool-scons found")
                
        except Exception as e:
            print(f"  ✗ Error: {e}")
    
    print(f"\n{'='*60}")
    print(f"Found: {files_found} files")
    print(f"Patched: {files_patched} files")
    print(f"{'='*60}")
    
    return files_patched > 0

if __name__ == "__main__":
    if fix_scons_dependencies():
        print("\n✓ SCons dependencies fixed!")
        exit(0)
    else:
        print("\n! No files were patched. Check your PlatformIO installation.")
        exit(1)
