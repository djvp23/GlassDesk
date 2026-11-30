import subprocess
import sys
import tempfile
import os
from pathlib import Path
import shutil

source = Path(__file__).resolve().parents[1] / 'scripts' / 'check_privacy.py'
with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    (root / 'scripts').mkdir()
    shutil.copy2(source, root / 'scripts' / 'check_privacy.py')
    subprocess.run(['git','init','-q'],cwd=root,check=True)
    target=root/'README.md'
    target.write_text('ghp' + '_' + 'A'*36,encoding='utf-8')
    subprocess.run(['git','add','README.md'],cwd=root,check=True)
    target.write_text('Safe working copy',encoding='utf-8')
    result=subprocess.run([sys.executable,str(root/'scripts'/'check_privacy.py')],cwd=root,capture_output=True,text=True)
    assert result.returncode==1 and 'staged' in result.stdout and 'GitHub token' in result.stdout
    assert 'A'*36 not in result.stdout
    subprocess.run(['git','add','README.md'],cwd=root,check=True)
    (root/'backup-settings.json').write_text('{}',encoding='utf-8')
    result=subprocess.run([sys.executable,str(root/'scripts'/'check_privacy.py')],cwd=root,capture_output=True,text=True)
    assert result.returncode==1 and 'unexpected file' in result.stdout
    (root/'backup-settings.json').unlink()
    env=os.environ.copy(); env['PATH']=''
    result=subprocess.run([sys.executable,str(root/'scripts'/'check_privacy.py')],cwd=root,capture_output=True,text=True,env=env)
    assert result.returncode==0 and 'Privacy check passed' in result.stdout
print('Privacy tests passed: staged secrets, unexpected files, and no-Git fallback.')
