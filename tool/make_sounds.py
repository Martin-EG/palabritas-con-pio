# Genera los sonidos cortos del juego (festejo, error, toque) como WAV.
import math, struct, wave, os
SR = 22050
def tone(notes, wave_type, path):
    data = []
    for f, d in notes:
        n = int(SR * d)
        for i in range(n):
            t = i / SR
            env = min(1, i / (SR * .02)) * math.exp(-3.5 * t / d)
            ph = (f * t) % 1
            v = (4 * abs(ph - .5) - 1) if wave_type == 'tri' else math.sin(2 * math.pi * f * t)
            data.append(int(v * env * .35 * 32767))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, 'w') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b''.join(struct.pack('<h', s) for s in data))
tone([(523, .12), (659, .12), (784, .12), (1047, .35)], 'tri', 'assets/sounds/yay.wav')
tone([(300, .18), (240, .28)], 'sin', 'assets/sounds/boop.wav')
tone([(880, .09)], 'tri', 'assets/sounds/pop.wav')
print('ok')
