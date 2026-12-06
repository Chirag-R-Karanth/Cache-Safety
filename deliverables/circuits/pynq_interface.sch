EESchema Schematic File Version 4
LIBS:Connector_Generic
EELAYER 29 0
EELAYER END
$Descr A4 11693 8268
encoding utf-8
Sheet 1 1
Title "Cache-Safety - PYNQ-Z2 logical interface"
Comment1 "Logical interface only; not a physical connector or fabrication schematic"
Comment2 "Pin assignments from fpga/constraints/pynq_z2.xdc"
$EndDescr
$Comp
L Connector_Generic:Conn_01x08 J1
U 1 1 60000001
P 5500 3500
F 0 "J1" H 5580 3492 50  0000 L CNN
F 1 "FPGA_LOGICAL_PORTS" H 5580 3401 50 0000 L CNN
F 2 "" H 5500 3500 50 0001 C CNN
F 3 "" H 5500 3500 50 0001 C CNN
  1 5500 3500
  1 0 0 -1
$EndComp
Wire Wire Line
  4000 3200 5300 3200
Text Label 4000 3200 0 50 ~ 0
CLK125_H16
Wire Wire Line
  4000 3300 5300 3300
Text Label 4000 3300 0 50 ~ 0
BTN0_D19
Wire Wire Line
  4000 3400 5300 3400
Text Label 4000 3400 0 50 ~ 0
SW0_M20
Wire Wire Line
  4000 3500 5300 3500
Text Label 4000 3500 0 50 ~ 0
SW1_M19
Wire Wire Line
  4000 3600 5300 3600
Text Label 4000 3600 0 50 ~ 0
LED0_R14
Wire Wire Line
  4000 3700 5300 3700
Text Label 4000 3700 0 50 ~ 0
LED1_P14
Wire Wire Line
  4000 3800 5300 3800
Text Label 4000 3800 0 50 ~ 0
LED2_N16
Wire Wire Line
  4000 3900 5300 3900
Text Label 4000 3900 0 50 ~ 0
LED3_M14
Text Notes 3700 2700 0 80 ~ 0
XC7Z020CLG400-1 | LVCMOS33
Text Notes 3700 4300 0 60 ~ 0
125 MHz -> MMCM -> 25 MHz -> RV32I + ILA
Text Notes 3700 4500 0 60 ~ 0
USB-JTAG programs FPGA via existing board circuitry.
Text Notes 3700 4700 0 60 ~ 0
J1 is a symbolic port list, NOT an external header.
$EndSCHEMATC
