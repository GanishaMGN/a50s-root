import sys, os

path = sys.argv[1]
needles = [b"PrebuiltGmsCore", b"Phonesky", b"com.google.android.gms", b"com.android.vending"]
found = {n: 0 for n in needles}
size = os.path.getsize(path)
CH = 8 * 1024 * 1024
overlap = 64
prev = b""
read = 0
with open(path, "rb") as f:
    while True:
        chunk = f.read(CH)
        if not chunk:
            break
        buf = prev + chunk
        for n in needles:
            found[n] += buf.count(n)
        prev = buf[-overlap:]
        read += len(chunk)
        if read % (512 * 1024 * 1024) < CH:
            print(f"  ...{read//(1024*1024)} MB", flush=True)

print(f"file : {path}")
print(f"size : {size/1024/1024/1024:.2f} GB")
for n, c in found.items():
    print(f"  {n.decode():28s} : {c}")
print("HAS_GMS" if found[b"PrebuiltGmsCore"] and found[b"Phonesky"] else "NO_GMS")
