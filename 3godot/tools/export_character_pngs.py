"""从横排全角色 PSD 导出单个透明立绘。只解码图层名为 1–10 的角色层。"""

from __future__ import annotations

import struct
import zlib
from pathlib import Path

from PIL import Image

PSD = Path(r"C:\Users\DREEM\Downloads") / "【gal】全角色（从左到右按剧情大纲中的序号排列）.psd"
OUT = Path(r"C:\Users\DREEM\Downloads\全角色立绘PNG")

# 周目故事大纲「一、角色形象描述」从左到右的序号。
NAMES = {
	"1": ("01", "罗琳达", "rolinda"),
	"2": ("02", "叶蒂娜", "yedina"),
	"3": ("03", "安德莉娅", "andrea"),
	"4": ("04", "茨贝拉", "tsibela"),
	"5": ("05", "特莉娜", "telina"),
	"6": ("06", "莫洛拉瓦", "molorava"),
	"7": ("07", "巴德别特", "badebiete"),
	"8": ("08", "哈夫", "hafu"),
	"9": ("09", "博莱斯", "bolai"),
	"10": ("10", "伊蕾娜", "ileina"),
}


def pascal_unicode_name(extra: bytes) -> str:
	keypos = extra.find(b"8BIMluni")
	if keypos < 0:
		return ""
	length = struct.unpack(">I", extra[keypos + 8 : keypos + 12])[0]
	data = extra[keypos + 12 : keypos + 12 + length]
	if len(data) < 4:
		return ""
	count = struct.unpack(">I", data[:4])[0]
	return data[4 : 4 + count * 2].decode("utf-16-be", errors="replace")


def parse_layers(f) -> tuple[list[dict], int]:
	f.seek(26)
	color_len = struct.unpack(">I", f.read(4))[0]
	f.seek(color_len, 1)
	res_len = struct.unpack(">I", f.read(4))[0]
	f.seek(res_len, 1)
	struct.unpack(">I", f.read(4))
	struct.unpack(">I", f.read(4))
	count = abs(struct.unpack(">h", f.read(2))[0])
	layers = []
	for _ in range(count):
		top, left, bottom, right = struct.unpack(">iiii", f.read(16))
		nch = struct.unpack(">H", f.read(2))[0]
		channels = []
		for _ch in range(nch):
			cid, clen = struct.unpack(">hI", f.read(6))
			channels.append((cid, clen))
		f.read(4)
		f.read(4)
		_opacity, _clip, flags, _filler = struct.unpack(">BBBB", f.read(4))
		extra_len = struct.unpack(">I", f.read(4))[0]
		extra = f.read(extra_len)
		layers.append(
			{
				"name": pascal_unicode_name(extra),
				"left": left,
				"top": top,
				"right": right,
				"bottom": bottom,
				"channels": channels,
				"flags": flags,
			}
		)
	return layers, f.tell()


def unpack_packbits(data: bytes, expected: int) -> bytes:
	out = bytearray()
	i = 0
	size = len(data)
	while i < size and len(out) < expected:
		n = data[i]
		i += 1
		if n == 128:
			continue
		if n < 128:
			take = n + 1
			out += data[i : i + take]
			i += take
		else:
			if i >= size:
				break
			out += bytes((data[i],)) * (257 - n)
			i += 1
	if len(out) < expected:
		out += bytes(expected - len(out))
	return bytes(out[:expected])


def decode_channel(blob: bytes, width: int, height: int) -> bytes:
	if width <= 0 or height <= 0:
		return b""
	compression = struct.unpack(">H", blob[:2])[0]
	data = blob[2:]
	expected = width * height
	if compression == 0:
		raw = data[:expected]
		if len(raw) < expected:
			raw += bytes(expected - len(raw))
		return raw
	if compression == 1:
		counts = [struct.unpack(">H", data[i * 2 : i * 2 + 2])[0] for i in range(height)]
		cursor = height * 2
		rows = bytearray()
		for count in counts:
			rows += unpack_packbits(data[cursor : cursor + count], width)
			cursor += count
		if len(rows) < expected:
			rows += bytes(expected - len(rows))
		return bytes(rows[:expected])
	if compression in (2, 3):
		raw = zlib.decompress(data)
		if compression == 3:
			decoded = bytearray(len(raw))
			for y in range(height):
				start = y * width
				prev = 0
				for x in range(width):
					prev = (raw[start + x] + prev) & 255
					decoded[start + x] = prev
			raw = bytes(decoded)
		if len(raw) < expected:
			raw += bytes(expected - len(raw))
		return raw[:expected]
	raise RuntimeError(f"不支持的通道压缩方式: {compression}")


def strip_matte(image: Image.Image, dist_max: int = 8, tolerance: int = 24) -> Image.Image:
	"""去掉贴着轮廓的一圈底色。透明区的颜色被存进了半透明和不透明边缘，叠在白底上会发灰。"""
	import numpy as np
	from scipy.ndimage import distance_transform_edt

	arr = np.asarray(image).copy()
	rgb = arr[:, :, :3].astype(np.int16)
	alpha = arr[:, :, 3]
	background = alpha <= 2
	if background.any() and not background.all():
		distance, index = distance_transform_edt(~background, return_indices=True)
		nearest = rgb[index[0], index[1]]
		difference = np.abs(rgb - nearest).sum(axis=2)
		kill = (distance <= dist_max) & (difference <= tolerance) & (alpha > 0)
		arr[kill, 3] = 0
	arr[arr[:, :, 3] == 0, :3] = 0
	return Image.fromarray(arr)


def trim_alpha(image: Image.Image) -> Image.Image:
	alpha = image.getchannel("A")
	box = alpha.getbbox()
	if box is None:
		return image
	return image.crop(box)


def main() -> None:
	OUT.mkdir(parents=True, exist_ok=True)
	with PSD.open("rb") as f:
		layers, data_pos = parse_layers(f)
		f.seek(data_pos)
		saved = []
		for layer in layers:
			width = layer["right"] - layer["left"]
			height = layer["bottom"] - layer["top"]
			decoded: dict[int, bytes] = {}
			want = layer["name"] in NAMES and width > 0 and height > 0
			for cid, clen in layer["channels"]:
				blob = f.read(clen)
				if len(blob) != clen:
					raise RuntimeError(f"图层 {layer['name']} 通道 {cid} 读取不足")
				if want:
					decoded[cid] = decode_channel(blob, width, height)
			if not want:
				continue
			missing = [cid for cid in (-1, 0, 1, 2) if cid not in decoded]
			if missing:
				raise RuntimeError(f"图层 {layer['name']} 缺少通道 {missing}，已有 {list(decoded)}")
			image = Image.merge(
				"RGBA",
				tuple(Image.frombytes("L", (width, height), decoded[cid]) for cid in (0, 1, 2, -1)),
			)
			image = trim_alpha(strip_matte(image))
			index, zh, en = NAMES[layer["name"]]
			path = OUT / f"{index}_{zh}.png"
			image.save(path, "PNG", optimize=True)
			saved.append((path.name, image.size, layer["left"], layer["top"]))
			print(f"saved {path.name} {image.size[0]}x{image.size[1]}", flush=True)
			image.close()

	sheet_h = 420
	thumbs = []
	for name, _size, _x, _y in saved:
		im = Image.open(OUT / name).convert("RGBA")
		scale = sheet_h / im.height
		thumb = im.resize((max(1, int(im.width * scale)), sheet_h), Image.Resampling.LANCZOS)
		thumbs.append(thumb)
		im.close()
	gap = 12
	sheet = Image.new("RGBA", (sum(t.width for t in thumbs) + gap * (len(thumbs) + 1), sheet_h + gap * 2), (0, 0, 0, 0))
	x = gap
	for thumb in thumbs:
		sheet.paste(thumb, (x, gap), thumb)
		x += thumb.width + gap
	sheet_path = OUT / "_预览.png"
	sheet.save(sheet_path, "PNG")
	print("sheet", sheet_path, sheet.size)


if __name__ == "__main__":
	main()
