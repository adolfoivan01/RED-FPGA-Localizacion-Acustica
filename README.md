# RED – Localización Acústica mediante FPGA

Proyecto final de Sistemas Embebidos  
Universidad de las Américas Puebla (UDLAP)  
Otoño 2026

![Verilog](https://img.shields.io/badge/HDL-Verilog-blue)
![FPGA](https://img.shields.io/badge/FPGA-DE10--Lite-red)
![ESP32](https://img.shields.io/badge/Hardware-ESP32-green)
![MATLAB](https://img.shields.io/badge/Software-MATLAB-orange)

## 1. Descripción del proyecto

RED es un prototipo de localización acústica basado en una FPGA DE10-Lite, diseñado para estimar la posición de un evento sonoro mediante el procesamiento digital de señales provenientes de cinco nodos acústicos simulados.

La FPGA genera y procesa muestras de audio, calcula la intensidad acumulada de cada nodo, selecciona los tres nodos con mayor intensidad y estima sus respectivos radios de distancia.

Los resultados se transmiten mediante comunicación UART hacia un ESP32, que funciona como puente serial entre la FPGA y MATLAB, donde se realiza la estimación geométrica y visualización de la posición del evento.

## 2. Objetivos

- Implementar un sistema de procesamiento digital de señales mediante FPGA.
- Simular una red de cinco nodos acústicos.
- Identificar los tres nodos con mayor intensidad acústica.
- Estimar distancias mediante una relación heurística entre intensidad y radio.
- Implementar comunicación UART entre FPGA, ESP32 y MATLAB.
- Estimar y representar gráficamente la posición de un evento acústico.

## 3. Arquitectura del sistema

```mermaid
flowchart TD
    subgraph FPGA["FPGA DE10-Lite"]
        A["5 nodos acústicos simulados"]
        B["Memorias ROM de 256 x 8 bits"]
        C["Muestreo a 48 kHz nominales"]
        D["Acumulación de intensidades"]
        E["Selección de los 3 nodos principales"]
        F["Estimación de radios"]
        G["Transmisor UART"]

        A --> B --> C --> D --> E --> F --> G
    end

    subgraph ESP["ESP32"]
        H["Recepción UART2 - GPIO 16"]
        I["Reenvío mediante puerto serial"]
        H --> I
    end

    subgraph PC["MATLAB"]
        J["Recepción y decodificación"]
        K["Intersección de circunferencias"]
        L["Estimación de posición"]
        M["Visualización gráfica"]
        J --> K --> L --> M
    end

    G -->|"115200 baud - 8N1"| H
    I -->|"Comunicación USB serial"| J
```

## 4. Especificaciones técnicas

| Parámetro | Especificación |
|---|---|
| FPGA | DE10-Lite |
| Familia FPGA | Intel MAX 10 |
| Lenguaje HDL | Verilog |
| Frecuencia de reloj | 50 MHz |
| Frecuencia nominal de muestreo | 48 kHz |
| Número de nodos acústicos | 5 |
| Muestras por nodo | 256 |
| Resolución de las muestras | 8 bits |
| Duración nominal de captura | 5.33 ms |
| Nodos seleccionados | 3 |
| Comunicación | UART |
| Velocidad de comunicación | 115200 baud |
| Configuración UART | 8N1 |
| Tamaño de trama | 10 bytes |
| Puente de comunicación | ESP32 |
| Procesamiento geométrico | MATLAB |

La frecuencia efectiva de muestreo es aproximadamente 48.03 kHz debido a la división entera del reloj de 50 MHz.

## 5. Estructura del repositorio

```text
RED-FPGA-Localizacion-Acustica/
│
├── fpga/
│   └── src/
│       ├── audio_rom_node.v
│       ├── audio_lut_5nodes.v
│       └── red_triangulation_top.v
│
├── esp32/
│   └── uart_bridge/
│       └── uart_bridge.ino
│
├── matlab/
│   └── red_triangulation.m
│
└── README.md
```

## 6. Implementación en FPGA

### 6.1. Generación de señales acústicas

El módulo [audio_rom_node.v](fpga/src/audio_rom_node.v) implementa una memoria ROM de 256 posiciones con muestras de 8 bits.

Las señales se generan mediante una combinación de oscilaciones, variaciones de amplitud, ruido determinista y decaimiento progresivo.

Cada nodo cuenta con parámetros independientes:

- NODE_ID: identificador del nodo.
- PEAK_AMP: amplitud máxima del impulso.
- IMPULSE_START: posición inicial del impulso.
- DECAY_SHIFT: parámetro de decaimiento.

Las muestras se encuentran centradas en un nivel de referencia de 128 y limitadas al intervalo de 0 a 255.

### 6.2. Red de nodos acústicos

El módulo [audio_lut_5nodes.v](fpga/src/audio_lut_5nodes.v) instancia cinco memorias ROM con diferentes características.

| Nodo | Amplitud máxima | Inicio del impulso | DECAY_SHIFT |
|---|---:|---:|---:|
| N0 | 98 | 38 | 4 |
| N1 | 12 | 26 | 4 |
| N2 | 120 | 68 | 4 |
| N3 | 34 | 30 | 4 |
| N4 | 22 | 13 | 4 |

Los cinco nodos comparten el reloj y la dirección de lectura, permitiendo el procesamiento concurrente de las muestras.

### 6.3. Cálculo de intensidad

El módulo [red_triangulation_top.v](fpga/src/red_triangulation_top.v) calcula la intensidad acumulada de cada nodo mediante la suma de las desviaciones absolutas de sus muestras respecto al nivel de referencia.

$$
I_n = \sum_{k=0}^{255}|x_n[k]-128|
$$

Donde:

- I_n representa la intensidad acumulada del nodo n.
- x_n[k] representa la muestra k del nodo n.
- 128 corresponde al nivel de referencia.

Este valor funciona como una métrica de actividad acústica y no como una medición física calibrada de intensidad sonora.

### 6.4. Estimación de radios

Las intensidades acumuladas se convierten en radios estimados mediante una función heurística implementada en Verilog.

| Intensidad acumulada | Radio asignado |
|---|---:|
| I >= 6000 | 15 m |
| 4000 <= I < 6000 | 25 m |
| 2500 <= I < 4000 | 40 m |
| 1200 <= I < 2500 | 60 m |
| I < 1200 | Radio variable |

Para intensidades inferiores a 1200 se utiliza:

$$
r = \max(20,\ 120-\lfloor I/32 \rfloor)
$$

### 6.5. Máquina de estados finitos

El funcionamiento principal de la FPGA se controla mediante una máquina de cinco estados.

```mermaid
stateDiagram-v2
    [*] --> S_IDLE

    S_IDLE --> S_IDLE: start_trig = 0
    S_IDLE --> S_CAPTURE: start_trig = 1
    S_CAPTURE --> S_CAPTURE: Captura de muestras
    S_CAPTURE --> S_CALC_INT: 256 muestras acumuladas
    S_CALC_INT --> S_RANK_TOP3
    S_RANK_TOP3 --> S_RANK_TOP3: Evaluación de nodos
    S_RANK_TOP3 --> S_SEND_UART: Top 3 seleccionado
    S_SEND_UART --> S_SEND_UART: Envío de bytes
    S_SEND_UART --> S_IDLE: Último byte solicitado
```

| Estado | Función |
|---|---|
| S_IDLE | Espera de la señal de activación. |
| S_CAPTURE | Lectura y acumulación de las muestras. |
| S_CALC_INT | Almacenamiento de las intensidades acumuladas. |
| S_RANK_TOP3 | Clasificación de nodos y estimación de radios. |
| S_SEND_UART | Envío de la trama de resultados. |

## 7. Protocolo de comunicación UART

La FPGA transmite una trama binaria de 10 bytes mediante UART a 115200 baud, utilizando un bit de inicio, ocho bits de datos y un bit de parada, sin paridad.

### Estructura de la trama

| Byte | Contenido | Descripción |
|---:|---|---|
| 0 | 0x24 | Carácter $ |
| 1 | 0x54 | Carácter T |
| 2 | 0x52 | Carácter R |
| 3 | 0x49 | Carácter I |
| 4 | top1_id | Identificador del primer nodo |
| 5 | top2_id | Identificador del segundo nodo |
| 6 | top3_id | Identificador del tercer nodo |
| 7 | rad0 | Radio del primer nodo |
| 8 | rad1 | Radio del segundo nodo |
| 9 | rad2 | Radio del tercer nodo |

Formato general:

```text
[$][T][R][I][ID1][ID2][ID3][R1][R2][R3]
```

Los identificadores y radios se transmiten como valores binarios de un byte, no como caracteres ASCII.

Para el escenario implementado, la trama esperada en hexadecimal es:

```text
24 54 52 49 02 00 03 19 28 3C
```

La trama no incluye terminador de línea ni checksum.

## 8. Puente de comunicación ESP32

El archivo [uart_bridge.ino](esp32/uart_bridge/uart_bridge.ino) configura el ESP32 como puente de comunicación serial.

| Parámetro | Configuración |
|---|---|
| Puerto de recepción | Serial2 |
| RXD2 | GPIO 16 |
| TXD2 | GPIO 17 |
| Baud rate | 115200 |
| Configuración | SERIAL_8N1 |
| Puerto hacia computadora | Serial |

El ESP32 recibe los bytes provenientes de la FPGA y los reenvía directamente mediante el puerto serial, sin modificar su contenido.

### Conexiones

| FPGA | ESP32 |
|---|---|
| uart_tx | GPIO 16 (RXD2) |
| GND | GND |

El GPIO 17 se configura como transmisor de Serial2, pero no se requiere para la comunicación unidireccional implementada.

Se deben utilizar niveles lógicos compatibles de 3.3 V y una referencia de tierra común.

## 9. Procesamiento en MATLAB

El archivo [red_triangulation.m](matlab/red_triangulation.m) recibe la trama transmitida por la FPGA y realiza la estimación geométrica de la posición del evento acústico.

### 9.1. Coordenadas de los nodos

| Nodo | X (m) | Y (m) |
|---|---:|---:|
| N0 | 0 | 0 |
| N1 | 60 | 15 |
| N2 | 60 | -20 |
| N3 | 45 | 80 |
| N4 | 10 | 160 |

### 9.2. Algoritmo de localización

1. Establecer la comunicación serial.
2. Identificar la cabecera $TRI.
3. Leer los seis bytes de datos.
4. Identificar los tres nodos seleccionados.
5. Recuperar sus coordenadas y radios.
6. Calcular las intersecciones de las primeras dos circunferencias.
7. Seleccionar la intersección con menor error respecto a la tercera circunferencia.
8. Representar gráficamente la posición estimada.

Cuando las primeras dos circunferencias no presentan una intersección válida, se utiliza un método de resolución lineal basado en las ecuaciones de distancia.

Si el sistema lineal es singular, se utiliza el centroide de los tres nodos seleccionados como aproximación de respaldo.

## 10. Requisitos

### Hardware

- FPGA DE10-Lite.
- ESP32 compatible con los GPIO utilizados.
- Computadora.
- Cables de conexión.
- Cable USB para programación de la FPGA.
- Cable USB para programación y comunicación del ESP32.

### Software

- Quartus Prime Lite Edition con soporte para MAX 10.
- Arduino IDE con soporte para ESP32.
- MATLAB con soporte para serialport.
- Git (opcional).

## 11. Instalación y ejecución

### 11.1. Descargar el repositorio

```bash
git clone https://github.com/adolfoivan01/RED-FPGA-Localizaci-n-Ac-stica.git
cd RED-FPGA-Localizaci-n-Ac-stica
```

También es posible descargarlo mediante la opción Code > Download ZIP de GitHub.

### 11.2. Configuración de Quartus

1. Crear un proyecto para la FPGA DE10-Lite.
2. Incorporar los archivos Verilog de fpga/src/.
3. Establecer red_triangulation_top como entidad principal.
4. Configurar las asignaciones físicas de los pines.
5. Compilar el proyecto.
6. Programar la FPGA mediante USB-Blaster.

Las señales principales que deben asignarse son:

- clk: reloj de 50 MHz.
- rst_n: reinicio activo en bajo.
- start_trig: activación de la captura.
- uart_tx: salida de comunicación UART.

Las salidas top1_id, top2_id, top3_id y frame_ready pueden utilizarse para observación y diagnóstico.

### 11.3. Configuración del ESP32

1. Abrir esp32/uart_bridge/uart_bridge.ino.
2. Seleccionar la tarjeta correspondiente en Arduino IDE.
3. Seleccionar el puerto de programación.
4. Compilar y cargar el programa.
5. Conectar uart_tx de la FPGA al GPIO 16 del ESP32.
6. Establecer una conexión GND común.
7. Conectar el ESP32 a la computadora.

### 11.4. Configuración de MATLAB

Abrir el archivo matlab/red_triangulation.m.

Modificar el puerto serial según la configuración de la computadora:

```matlab
puerto = 'COM25';
baud = 115200;
```

Para consultar los puertos disponibles:

```matlab
serialportlist("available")
```

Posteriormente:

1. Cerrar cualquier monitor serial que esté utilizando el puerto.
2. Ejecutar el script de MATLAB.
3. Esperar el mensaje de recepción de la trama.
4. Reiniciar y activar la captura de la FPGA según el montaje.
5. Observar los resultados numéricos y gráficos.

## 12. Resultados esperados

A partir de las muestras generadas por las cinco memorias ROM, se obtienen las siguientes intensidades acumuladas:

| Nodo | Intensidad acumulada | Clasificación |
|---|---:|---:|
| N2 | 4069 | 1 |
| N0 | 3340 | 2 |
| N3 | 1304 | 3 |
| N4 | 1036 | 4 |
| N1 | 625 | 5 |

Los tres nodos seleccionados y sus radios correspondientes son:

| Orden | Nodo | Radio estimado |
|---|---|---:|
| 1 | N2 | 25 m |
| 2 | N0 | 40 m |
| 3 | N3 | 60 m |

La posición estimada mediante el algoritmo de MATLAB es:

$$
(X,Y) \approx (39.62,-5.53)\ \text{m}
$$

La visualización gráfica incluye:

- Posiciones de los cinco nodos.
- Identificación de los tres nodos principales.
- Circunferencias correspondientes a los radios estimados.
- Posición estimada del evento acústico.

Estos resultados corresponden al escenario simulado mediante las memorias ROM.

## 13. Alcance y limitaciones

- Las señales acústicas se generan internamente mediante memorias ROM.
- No se utilizan micrófonos físicos en la implementación actual.
- La intensidad acumulada es una métrica digital, no una medición calibrada en unidades físicas.
- Los radios se calculan mediante una relación heurística.
- La estimación geométrica se realiza en MATLAB y no directamente en la FPGA.
- No se implementan técnicas TDOA.
- El protocolo UART no incluye verificación de integridad mediante checksum.
- La posición obtenida constituye una aproximación y no necesariamente coincide con la intersección exacta de las tres circunferencias.

## 14. Trabajo futuro

- Incorporar micrófonos y sensores acústicos físicos.
- Implementar adquisición de señales en tiempo real.
- Calibrar la relación entre intensidad y distancia.
- Incorporar técnicas de localización mediante TDOA.
- Implementar mecanismos de validación de tramas.
- Evaluar el sistema en escenarios reales.
- Ampliar la cantidad de nodos acústicos.
- Integrar el procesamiento geométrico directamente en hardware.

## 15. Contexto académico

Proyecto desarrollado como parte de la materia de Sistemas Embebidos de la Universidad de las Américas Puebla.

La implementación integra conocimientos de diseño digital, máquinas de estados finitos, memorias ROM, procesamiento de señales, comunicación serial y sistemas embebidos, aplicados a un prototipo de localización acústica.
