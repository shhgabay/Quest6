import math
import os
import random
import shutil
import struct
import subprocess
import wave
from PIL import Image, ImageDraw

OUT_DIR = os.path.join("assets", "cutscenes")
os.makedirs(OUT_DIR, exist_ok=True)

STAGE_THEMES = {
    1: ("LOBBY RIFT", (234, 88, 12), (56, 189, 248), 110.0, 440.0),
    2: ("THERMAL ARCHIVE", (220, 38, 38), (14, 165, 233), 123.47, 493.88),
    3: ("CLOCKWORK STEAM", (245, 158, 11), (56, 189, 248), 130.81, 523.25),
    4: ("MIRROR GALLERY", (234, 88, 12), (125, 211, 252), 146.83, 587.33),
    5: ("THERMAL LAB", (239, 68, 68), (34, 211, 238), 98.0, 392.0),
    6: ("GLASS KILN", (249, 115, 22), (2, 132, 199), 110.0, 493.88),
    7: ("RESONANCE HALL", (234, 88, 12), (56, 189, 248), 164.81, 659.25),
    8: ("SHADOW MAZE", (194, 65, 12), (3, 105, 161), 87.31, 349.23),
    9: ("BALANCE REACTOR", (234, 88, 12), (56, 189, 248), 138.59, 554.37),
    10: ("ARCHITECT CORE", (250, 204, 21), (56, 189, 248), 110.0, 659.25),
}


def synthesize_stage_wav(
    wav_path: str,
    seconds: float,
    fire_base_hz: float,
    ice_base_hz: float,
    stage_num: int,
    sample_rate: int = 22050,
) -> None:
    total_samples = int(sample_rate * seconds)
    fire_phase = 0.0
    ice_phase = 0.0
    chime_phase = 0.0

    with wave.open(wav_path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)

        frames = bytearray()
        for i in range(total_samples):
            t = i / float(max(total_samples - 1, 1))
            dt = 1.0 / sample_rate

            # Fire side dominates early/left, ice side dominates later/right, crossing at t=0.5
            fire_weight = 0.78 * (1.0 - 0.65 * t) + 0.15 * math.sin(t * math.pi * 2.0)
            ice_weight = 0.25 + 0.72 * t + 0.15 * math.cos(t * math.pi * 2.0)

            # Warm rumble + rising thermal harmonic
            fire_hz = fire_base_hz * (1.0 + 0.22 * math.sin(t * math.pi * 2.0 + stage_num * 0.4))
            saw_wave = 2.0 * ((fire_phase * fire_hz) % 1.0) - 1.0
            warm_sub = math.sin(2.0 * math.pi * (fire_hz * 0.5) * fire_phase)
            fire_sample = (0.55 * saw_wave + 0.45 * warm_sub) * fire_weight * 0.28

            # Crystalline ice shimmer + stepped bell-like notes
            step_idx = int(t * 8.0) % 4
            ratios = [1.0, 1.25, 1.5, 1.875]
            ice_hz = ice_base_hz * ratios[step_idx]
            ice_shimmer = math.sin(2.0 * math.pi * ice_hz * ice_phase)
            ice_overtone = math.sin(2.0 * math.pi * (ice_hz * 2.0) * ice_phase) * 0.35
            ice_sample = (ice_shimmer + ice_overtone) * ice_weight * 0.20

            # Center rift energy sweep peaking mid-cutscene
            rift_env = math.sin(t * math.pi) ** 2
            rift_hz = 220.0 + 660.0 * rift_env + stage_num * 18.0
            rift_sample = math.sin(2.0 * math.pi * rift_hz * chime_phase) * rift_env * 0.14

            # Smooth fade-in and fade-out
            fade_in = min(1.0, (i / float(sample_rate)) / 0.15)
            fade_out = min(1.0, ((total_samples - 1 - i) / float(sample_rate)) / 0.25)
            env = fade_in * fade_out

            mixed = max(-0.9, min(0.9, (fire_sample + ice_sample + rift_sample) * env))
            frames.extend(struct.pack("<h", int(mixed * 32767.0)))

            fire_phase += dt
            ice_phase += dt
            chime_phase += dt

        wf.writeframes(frames)


def draw_starfield(draw: ImageDraw.ImageDraw, w: int, h: int, t: float, seed: int) -> None:
    rng = random.Random(seed + 101)
    for _ in range(75):
        sx = rng.randint(0, w - 1)
        sy = rng.randint(0, h - 1)
        r = rng.choice([1, 2, 2])
        twinkle = 0.45 + 0.55 * math.sin(t * 7.0 + sx * 0.03 + sy * 0.05)
        c = int(170 * twinkle)
        draw.ellipse([sx - r, sy - r, sx + r, sy + r], fill=(c, min(255, c + 40), 255))


def draw_fire_side(
    draw: ImageDraw.ImageDraw, split_x: int, h: int, t: float, fire_col: tuple, seed: int
) -> None:
    if split_x <= 0:
        return
    draw.rectangle([0, 0, split_x, h], fill=(24, 9, 4))
    step = 18
    for x in range(0, split_x + step, step):
        wave = math.sin(t * 9.0 + x * 0.04 + seed) * 28.0 + math.cos(t * 5.0 - x * 0.02) * 16.0
        flame_top = int(h * 0.42 + wave)
        flame_top = max(40, min(h - 60, flame_top))
        draw.polygon(
            [
                (x, h),
                (x + step // 2, flame_top),
                (x + step, h),
            ],
            fill=fire_col,
        )
        draw.polygon(
            [
                (x + 3, h),
                (x + step // 2, min(h - 10, flame_top + 45)),
                (x + step - 3, h),
            ],
            fill=(250, 204, 21),
        )

    rng = random.Random(seed + int(t * 25))
    for _ in range(18):
        px = rng.randint(0, max(1, split_x - 10))
        py = int(h - ((t * 520 + rng.randint(0, h)) % h))
        rad = rng.randint(2, 5)
        draw.ellipse([px - rad, py - rad, px + rad, py + rad], fill=(254, 240, 138))


def draw_ice_side(
    draw: ImageDraw.ImageDraw, split_x: int, w: int, h: int, t: float, ice_col: tuple, seed: int
) -> None:
    if split_x >= w:
        return
    draw.rectangle([split_x, 0, w, h], fill=(5, 18, 34))
    step = 34
    for x in range(split_x, w + step, step):
        spike_len = int(95 + 45 * math.sin(t * 5.5 + x * 0.03 + seed))
        draw.polygon(
            [
                (x, 0),
                (x + step // 2, spike_len),
                (x + step, 0),
            ],
            fill=ice_col,
        )
        draw.polygon(
            [
                (x + 5, 0),
                (x + step // 2, max(20, spike_len - 28)),
                (x + step - 5, 0),
            ],
            fill=(224, 242, 254),
        )

    rng = random.Random(seed + 500 + int(t * 20))
    for _ in range(22):
        sx = rng.randint(min(w - 2, split_x + 6), w - 6)
        sy = int(((t * 360 + rng.randint(0, h)) % h))
        rad = rng.randint(2, 4)
        draw.rectangle([sx - rad, sy - rad, sx + rad, sy + rad], fill=(186, 230, 253))


def draw_center_rift(draw: ImageDraw.ImageDraw, split_x: int, w: int, h: int, t: float) -> None:
    pulse = 0.65 + 0.35 * math.sin(t * 16.0)
    core_w = int((18 + 95 * math.sin(t * math.pi)) * pulse)
    draw.rectangle(
        [max(0, split_x - core_w), 0, min(w, split_x + core_w), h],
        fill=(254, 249, 195),
    )

    cy = h // 2
    for idx in range(3):
        ring_r = int(28 + idx * 34 + (t * 140) % 70)
        draw.ellipse(
            [split_x - ring_r, cy - ring_r, split_x + ring_r, cy + ring_r],
            outline=(250, 204, 21) if idx % 2 == 0 else (125, 211, 252),
            width=3,
        )

    spark_y = int(h * (0.25 + 0.5 * math.sin(t * math.pi * 2.0)))
    draw.ellipse([split_x - 10, spark_y - 10, split_x + 10, spark_y + 10], fill=(217, 119, 6))
    draw.ellipse([split_x - 5, spark_y - 5, split_x + 5, spark_y + 5], fill=(254, 240, 138))


def render_stage_ogv(stage_num: int, fps: int = 24, seconds: int = 3) -> None:
    label_text, fire_col, ice_col, fire_hz, ice_hz = STAGE_THEMES.get(
        stage_num, ("POLARITY RIFT", (234, 88, 12), (56, 189, 248), 110.0, 440.0)
    )
    tmp_dir = os.path.join(OUT_DIR, f"_tmp_s{stage_num}")
    os.makedirs(tmp_dir, exist_ok=True)
    w, h = 960, 540
    total_frames = fps * seconds

    for f in range(total_frames):
        t = f / max(total_frames - 1, 1)
        img = Image.new("RGB", (w, h), (6, 10, 22))
        draw = ImageDraw.Draw(img)

        split_x = int(w * (0.22 + 0.56 * (0.5 - 0.5 * math.cos(t * math.pi))))
        draw_starfield(draw, w, h, t, stage_num)
        draw_fire_side(draw, split_x, h, t, fire_col, stage_num)
        draw_ice_side(draw, split_x, w, h, t, ice_col, stage_num)
        draw_center_rift(draw, split_x, w, h, t)

        draw.rectangle([28, 24, 420, 68], fill=(10, 15, 30))
        draw.rectangle([28, 24, 420, 68], outline=(250, 204, 21), width=2)
        draw.text((42, 38), f"STAGE {stage_num:02d}  |  {label_text}", fill=(250, 204, 21))

        img.save(os.path.join(tmp_dir, f"frame_{f:04d}.png"))

    wav_path = os.path.join(tmp_dir, f"stage_{stage_num}_audio.wav")
    synthesize_stage_wav(wav_path, float(seconds), fire_hz, ice_hz, stage_num)

    out_ogv = os.path.join(OUT_DIR, f"stage_{stage_num}.ogv")
    if shutil.which("ffmpeg"):
        cmd = [
            "ffmpeg",
            "-y",
            "-framerate",
            str(fps),
            "-i",
            os.path.join(tmp_dir, "frame_%04d.png"),
            "-i",
            wav_path,
            "-c:v",
            "libtheora",
            "-q:v",
            "8",
            "-pix_fmt",
            "yuv420p",
            "-c:a",
            "libvorbis",
            "-q:a",
            "5",
            "-shortest",
            out_ogv,
        ]
        subprocess.run(cmd, check=False)
        shutil.rmtree(tmp_dir, ignore_errors=True)
        print(f"Created {out_ogv} (with fire & ice audio)")
    else:
        print(f"FFmpeg not found in PATH. Saved frames and WAV to {tmp_dir}")


if __name__ == "__main__":
    for s in range(1, 11):
        render_stage_ogv(s)
    print("Done! Check:", OUT_DIR)