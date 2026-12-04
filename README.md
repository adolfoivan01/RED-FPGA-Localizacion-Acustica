# RED – Localización Acústica mediante FPGA

Proyecto final de la materia de Sistemas Embebidos  
Universidad de las Américas Puebla (UDLAP)  
Otoño 2026

## Integrantes

- Gustavo Alejandro Moreno Torres
- Adolfo Iván Pérez Núñez

## Descripción del proyecto

RED es un prototipo de localización acústica basado en una FPGA
DE10-Lite, que permite estimar la posición de una fuente sonora
mediante el procesamiento digital de señales provenientes de
cinco nodos acústicos simulados.

El sistema procesa las muestras de audio, calcula su intensidad,
identifica los tres nodos con mayor intensidad y transmite sus
resultados mediante comunicación UART hacia un ESP32, que
funciona como puente de comunicación con MATLAB.

Finalmente, MATLAB realiza una estimación geométrica de la
posición de la fuente sonora y representa gráficamente los
resultados obtenidos.

## Objetivos

- Implementar un sistema de procesamiento acústico mediante FPGA.
- Simular una red distribuida de cinco nodos acústicos.
- Identificar los tres nodos con mayor intensidad.
- Establecer comunicación serial entre FPGA, ESP32 y MATLAB.
- Estimar y visualizar la ubicación de una fuente sonora.

## Arquitectura del sistema

```mermaid
flowchart TD
    A[Cinco nodos acústicos simulados] --> B[Memorias ROM]
    B --> C[Procesamiento digital en FPGA]
    C --> D[Cálculo de intensidades]
    D --> E[Selección de los tres nodos principales]
    E --> F[Estimación de radios]
    F --> G[Comunicación UART]
    G --> H[ESP32]
    H --> I[MATLAB]
    I --> J[Localización acústica y visualización]
```

## Características técnicas

| Característica | Especificación |
|---|---|
| FPGA | DE10-Lite |
| Lenguaje HDL | Verilog |
| Frecuencia de reloj | 50 MHz |
| Frecuencia nominal de muestreo | 48 kHz |
| Nodos acústicos | 5 |
| Muestras por nodo | 256 |
| Resolución | 8 bits |
| Nodos seleccionados | 3 |
| Comunicación | UART |
| Velocidad de transmisión | 115200 baud |
| Configuración UART | 8N1 |
| Puente de comunicación | ESP32 |
| Procesamiento y visualización | MATLAB |

## Estructura del repositorio

```text
RED-FPGA-Localizacion-Acustica/
├── fpga/
│   └── src/
│       ├── audio_rom_node.v
│       ├── audio_lut_5nodes.v
│       └── red_triangulation_top.v
├── esp32/
│   └── uart_bridge/
│       └── uart_bridge.ino
├── matlab/
│   └── red_triangulation.m
└── README.md
```

## Descripción de los módulos

| Archivo | Función |
|---|---|
| audio_rom_node.v | Generación y almacenamiento de muestras acústicas simuladas. |
| audio_lut_5nodes.v | Integración de las cinco memorias ROM correspondientes a los nodos acústicos. |
| red_triangulation_top.v | Módulo principal: muestreo, cálculo de intensidades, selección de nodos, estimación de radios y transmisión UART. |
| uart_bridge.ino | Puente de comunicación serial entre la FPGA y la computadora mediante ESP32. |
| red_triangulation.m | Recepción, procesamiento y visualización de los datos en MATLAB. |

## Requisitos de hardware

- Tarjeta FPGA DE10-Lite.
- ESP32.
- Computadora.
- Cables de conexión GPIO.
- Cable USB para programación y comunicación.

## Requisitos de software

- Quartus Prime Lite Edition con soporte para MAX 10.
- Arduino IDE con soporte para ESP32.
- MATLAB con soporte para comunicación serial.
- Git (opcional).

## Instrucciones de implementación

### 1. Descargar el repositorio

```bash
git clone https://github.com/adolfoivan01/RED-FPGA-Localizaci-n-Ac-stica.git
```

### 2. Configurar la FPGA

1. Abrir Quartus Prime.
2. Crear un proyecto compatible con la DE10-Lite.
3. Incorporar los tres archivos Verilog ubicados en `fpga/src/`.
4. Configurar `red_triangulation_top` como entidad principal.
5. Realizar las asignaciones de pines correspondientes
   al montaje físico.
6. Compilar el proyecto.
7. Programar la FPGA mediante USB-Blaster.

### 3. Configurar el ESP32

1. Abrir `esp32/uart_bridge/uart_bridge.ino` en Arduino IDE.
2. Seleccionar la tarjeta ESP32 correspondiente.
3. Verificar las asignaciones UART del programa.
4. Compilar y cargar el código.
5. Conectar la salida UART de la FPGA con la entrada UART
   del ESP32 y establecer una tierra común.
6. Conectar el ESP32 a la computadora mediante USB.

### 4. Ejecutar MATLAB

1. Abrir `matlab/red_triangulation.m`.
2. Configurar el puerto serial correspondiente al ESP32.
3. Verificar la velocidad de comunicación.
4. Ejecutar el script.
5. Activar el disparador de captura de la FPGA.
6. Visualizar la posición estimada de la fuente acústica.

## Protocolo de comunicación

La FPGA transmite un paquete de 10 bytes identificado mediante
la cabecera `$TRI`.

El paquete contiene los identificadores de los tres nodos
seleccionados y sus radios estimados, permitiendo que MATLAB
realice el procesamiento geométrico correspondiente.

## Resultados esperados

Para el escenario acústico simulado se esperan los siguientes
resultados:

| Orden | Nodo | Radio estimado |
|---|---|---|
| 1 | N2 | 25 m |
| 2 | N0 | 40 m |
| 3 | N3 | 60 m |

Posición aproximada de la fuente acústica:

**(X, Y) = (39.6, -5.5) m**

## Alcance y limitaciones

El proyecto constituye una prueba de concepto basada en
señales acústicas simuladas mediante memorias ROM.

La estimación de distancia se realiza a partir de la intensidad
acumulada de las muestras, mientras que la localización se
obtiene mediante un procedimiento geométrico en MATLAB.

Los radios obtenidos representan aproximaciones y no mediciones
de distancia física calibradas.

La implementación actual no utiliza micrófonos físicos ni
técnicas de diferencia de tiempo de llegada (TDOA).

## Trabajo futuro

- Incorporación de sensores acústicos físicos.
- Adquisición de señales de audio en tiempo real.
- Calibración de la relación entre intensidad y distancia.
- Implementación de algoritmos TDOA.
- Evaluación experimental en escenarios reales.
- Ampliación de la red de nodos acústicos.

## Contexto académico

Proyecto desarrollado como parte de la materia de Sistemas
Embebidos de la Universidad de las Américas Puebla, con el
propósito de explorar soluciones de procesamiento digital
y localización acústica mediante dispositivos FPGA.

<img width="1244" height="1793" alt="imagen" src="https://github.com/user-attachments/assets/36bb1fc5-580f-4a61-a391-8c274886e6b9" />

