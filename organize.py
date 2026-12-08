import glob, os, shutil
os.makedirs('lib', exist_ok=True)
os.makedirs('assets', exist_ok=True)
for f in glob.glob('*.dart'):
    shutil.move(f, 'lib/' + f)
shutil.move('icon.png', 'assets/icon.png')
