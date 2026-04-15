#!/bin/bash
echo "Introduza el precio del item:"
 read  precio
 if [ $precio -gt 1500 ];
 then
          echo "Pago rechazado"
 else
          echo "Pago aceptado"
 fi
