#!/usr/bin/env python3

#Librerias
import cv2
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

# Cargar imagen
img = cv2.imread("Lena_img.jpeg")
# Verificar que la imagen se haya cargado correctamente
if img is None:
    print("Error: no se pudo cargar la imagen.")
    exit()

# Convertir de BGR a escala de grises
gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
gray.tofile("Lena.raw")

# Mostrar información básica
print("Dimensiones:", gray.shape)
print("Tipo de dato:", gray.dtype)



# -------------------------
# Variant A: OpenCV Sobel
# -------------------------
# Gradiente horizontal
gx_cv = cv2.Sobel(gray, cv2.CV_64F, 1, 0, ksize=3,borderType=cv2.BORDER_CONSTANT) #cv2.Sobel(imagen, tipo, dx, dy, ksize)

# Gradiente vertical
gy_cv = cv2.Sobel(gray, cv2.CV_64F, 0, 1, ksize=3,borderType=cv2.BORDER_CONSTANT) #cv2.Sobel(imagen, tipo, dx, dy, ksize)

# Magnitud: |Gx| + |Gy|
mag_cv = np.abs(gx_cv) + np.abs(gy_cv)


# Saturar a 8 bits
output_cv = np.clip(mag_cv, 0, 255).astype(np.uint8)



# -------------------------
# Variant B: Sobel manual
# -------------------------
# Kernels Sobel
Gx = np.array([
    [-1, 0, 1],
    [-2, 0, 2],
    [-1, 0, 1]
])
Gy = np.array([
    [1, 2, 1],
    [0, 0, 0],
    [-1, -2, -1]
])

# Zero-padding de 1 pixel alrededor de la imagen
padded = np.pad(gray, ((1, 1), (1, 1)), mode='constant', constant_values=0) 

# Crear matriz de salida
output_manual = np.zeros_like(gray)
height, width = gray.shape
print("Height:", height)
print("Width:", width)


# Recorrer todos los pixeles
for y in range(height):
    for x in range(width):
        # Ventana 3x3 alrededor del pixel
        window = padded[y:y+3, x:x+3]
        # Convolución con Gx y Gy
        gx = np.sum(window * Gx)
        gy = np.sum(window * Gy)


        # Magnitud
        mag = abs(gx) + abs(gy)

        # Saturación a 8 bits
        output_manual[y, x] = min(255, mag)


# -------------------------
# Comparación
# -------------------------
same = np.array_equal(output_cv, output_manual)
print("¿Las dos variantes son iguales?", same)


# -------------------------
# Visualización
# -------------------------
plt.figure(figsize=(12, 4))



# Imagen en escala de grises
plt.subplot(1, 3, 1)
plt.imshow(gray, cmap='gray')
plt.title("Original - Grayscale")
plt.axis("off")



# Variant A
plt.subplot(1, 3, 2)
plt.imshow(output_cv, cmap='gray')
plt.title("Sobel - OpenCV")
plt.axis("off")



# Variant B
plt.subplot(1, 3, 3)
plt.imshow(output_manual, cmap='gray')
plt.title("Sobel - Manual")
plt.axis("off")


plt.savefig("sobel_result.png")
print("Resultado guardado en sobel_result.png")


# -------------------------
# Imagen de referencia para comparación con C
# -------------------------

cv2.imwrite("lena_edge_py.png", output_manual)

print("Imagen de referencia guardada en lena_edge_py.png")
print("Dimensiones:", output_manual.shape)
print("Tipo de dato:", output_manual.dtype)