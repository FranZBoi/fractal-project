def generate_fire_palette(iter_max=10000, filename="palette_fire_10000.coe"):
    with open(filename, "w") as f:
        
        f.write("memory_initialization_radix=16;\n")
        f.write("memory_initialization_vector=\n")
        
        for i in range(iter_max + 1):
            if i == iter_max:
                r, g, b = 0, 0, 0
            else:
                t = (i % 64) / 63.0 
                if t < 0.33:
                    r, g, b = int(t*3*255), 0, 0
                elif t < 0.66:
                    r, g, b = 255, int((t-0.33)*3*255), 0
                else:
                    r, g, b = 255, 255, int((t-0.66)*3*255)
            
            r_4bit = (r >> 4) & 0xF
            g_4bit = (g >> 4) & 0xF
            b_4bit = (b >> 4) & 0xF
            
            couleur_12bit = (r_4bit << 8) | (g_4bit << 4) | b_4bit
            
            if i == iter_max:
                f.write(f"{couleur_12bit:03X};\n")
            else:
                f.write(f"{couleur_12bit:03X},\n")
                
    print(f"Fichier '{filename}' généré avec succès ! Il contient {iter_max + 1} couleurs.")

generate_fire_palette(10000)