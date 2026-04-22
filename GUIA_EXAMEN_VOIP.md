# Guia Examen VoIP

## Objetivo

Esta guia esta pensada para un examen practico parecido al ejemplo que has pasado:

- hay varios terminales SIP
- hay suficientes terminales como para que no compense configurarlos "a mano" uno por uno sin plantillas
- hay que usar templates
- hay que comprobar registros con SIPp
- hay que construir un dialplan con restricciones
- puede haber buzon de voz y alguna extension especial

La idea no es memorizar lineas exactas, sino entender el metodo para resolver cualquier variante razonable del examen.

## Que te estan evaluando realmente

Aunque el enunciado cambie la historia, casi siempre te evaluan estas cuatro cosas:

1. Definir correctamente terminales SIP en Asterisk.
2. Verificar que se registran con SIPp.
3. Construir un dialplan con permisos y restricciones.
4. Anadir algun servicio adicional: voicemail, IVR, control horario o similar.

El examen de ejemplo encaja exactamente en ese patron:

- crear terminales usando templates
- registrar todos con SIPp
- definir quien puede llamar a quien
- anadir un buzon de voz a administracion
- crear una extension para consultarlo

## Idea central de todo el bloque

Tienes que separar mentalmente el problema en dos capas:

1. Capa SIP:
   quien existe, como se autentica y como se registra.

2. Capa dialplan:
   que puede hacer cada uno cuando marca una extension.

Esto es clave porque mucha gente mezcla ambas cosas.

Un terminal puede estar perfectamente definido y registrarse bien, pero aun asi no poder llamar a nadie si el dialplan no lo permite.

## Parte 1: Como pensar Asterisk en el examen

### 1.1. La triada obligatoria: endpoint, aor, auth

Cada terminal SIP necesita tres piezas:

- `endpoint`: comportamiento del terminal
- `aor`: contactos y registro
- `auth`: autenticacion por usuario y password

Si un terminal existe, tiene que aparecer en los tres sitios.

Ejemplo conceptual:

- terminal `admin`
- endpoint `admin`
- aor `admin`
- auth `admin`

Todo tiene que cuadrar en nombres.

### 1.2. Que hace cada fichero

Normalmente trabajaras en estos archivos:

- `pjsip.endpoint_custom.conf`
- `pjsip.aor_custom.conf`
- `pjsip.auth_custom.conf`
- `extensions_custom.conf`
- `voicemail.conf`

Y en algunos casos crearas archivos auxiliares y los engancharas con `#include`, por ejemplo:

- `pjsip.endpoint_examen.conf`
- `pjsip.aor_examen.conf`
- `pjsip.auth_examen.conf`
- `extensions_examen.conf`

### 1.3. Por que usar templates

Si hay muchos terminales, copiar y pegar todo entero para cada uno es mala idea:

- tardas mas
- te equivocas mas
- si cambias un codec o un parametro comun, tienes que tocarlo muchas veces

Por eso el examen suele pedir templates.

Ejemplo de template:

```ini
[terminal-base](!)
type=endpoint
disallow=all
allow=ulaw,alaw,gsm
dtmf_mode=rfc4733
rtp_symmetric=yes
rewrite_contact=yes
context=from-default
```

Ese bloque no es un terminal real. Es una plantilla.

Luego creas terminales heredando:

```ini
[admin](terminal-base)
auth=admin
aors=admin
context=from-admin
```

Esto significa:

- `admin` hereda toda la configuracion comun de `terminal-base`
- y particulariza `auth`, `aors` y `context`

Lo mismo se hace con `aor` y `auth`.

## Parte 2: Como leer el enunciado correctamente

Antes de escribir nada, traduce el enunciado a una tabla.

No empieces programando sin haber extraido esto.

### 2.1. Tabla minima que debes sacar

```text
Nombre SIP    Extension    Contexto      Puede llamar a
admin         0            from-admin    alumnos
prof          22           from-prof     admin, alumnos
alumn-3       3            from-alumn    admin, prof
alumn-4       4            from-alumn    admin, prof
alumn-5       5            from-alumn    admin, prof
```

Y ademas:

```text
Extensiones especiales
9200 -> consultar buzon de admin
```

Y ademas:

```text
Llamadas prohibidas
- alumnos no pueden llamarse entre si
- admin no escucha otros buzones
- etc.
```

### 2.2. Preguntas que siempre debes responder al leer el enunciado

1. Cuantos grupos o roles hay?
2. Que terminales hay en cada grupo?
3. Que extension marca cada uno?
4. Que nombre SIP tiene cada uno?
5. Quien puede llamar a quien?
6. Que llamadas deben quedar prohibidas?
7. Hay voicemail, IVR, horario o emergencias?
8. Que archivos piden entregar y con que nombre exacto?

Si eso no lo tienes claro, no sigas.

## Parte 3: Metodo universal para afrontar el examen

Este es el orden correcto. No improvises otro si no hace falta.

### Paso 1. Crear los terminales SIP

Primero construyes:

- `endpoint`
- `aor`
- `auth`

Si hay muchos terminales:

- usa templates
- pon nombres consistentes
- agrupa por rol si te ayuda

### Paso 2. Reiniciar Asterisk

Despues de tocar configuracion:

```bash
sudo docker-compose restart
```

Sin esto, muchas pruebas te confundiran porque Asterisk sigue usando la configuracion vieja.

### Paso 3. Probar registros con SIPp

Antes de tocar el dialplan, comprueba que todos los terminales se registran.

Si no registran:

- no sigas con el dialplan
- arregla primero nombres, passwords, `auth`, `aor`, `endpoint`

Para un examen con varios terminales, lo normal es usar el escenario XML de registro multiple y un CSV.

La logica del registro es:

1. SIPp envia `REGISTER`
2. Asterisk responde `401 Unauthorized`
3. SIPp reenvia `REGISTER` con autenticacion
4. Asterisk responde `200 OK`

Usa como base el XML tipo `uac_register_multiple.xml`, que esta preparado para leer:

- `[field0]` como identidad SIP del terminal
- `[field1]` como linea de autenticacion

Ejemplo de CSV:

```csv
SEQUENTIAL
admin;[authentication username=admin password=clave123]
prof;[authentication username=prof password=clave123]
alumn-3;[authentication username=alumn-3 password=clave123]
alumn-4;[authentication username=alumn-4 password=clave123]
alumn-5;[authentication username=alumn-5 password=clave123]
```

Ejemplo de comando:

```bash
sipp <IP_PBX> -sf uac_register_examen.xml -inf register_examen.csv -m N -l N -i <IP_LOCAL> -trace_msg -trace_err
```

Se considera correcto si:

- SIPp llega a `200 OK` para todos los terminales
- las estadisticas finales no muestran errores de autenticacion
- el log de mensajes confirma el registro correcto

Si quieres depurar desde Asterisk:

```bash
sudo docker exec -it izpbx bash
asterisk -r
pjsip show endpoints
pjsip show contacts
```

### Paso 4. Disenar los contextos

Aqui decides la politica de permisos.

No empieces escribiendo extensiones aleatorias. Primero define:

- contexto de admin
- contexto de profesor
- contexto de alumnos
- contexto comun si hay extensiones compartidas

### Paso 5. Escribir el dialplan

Ahora ya escribes las extensiones.

Piensa siempre asi:

- que numeros se pueden marcar?
- a que endpoint redirigen?
- hay patron o extension fija?
- hace falta `Dial`, `Playback`, `Hangup`, `VoiceMail`, etc.?

### Paso 6. Anadir servicios extra

Si el enunciado pide buzon, IVR u horario, se anade despues de tener lo basico funcionando.

### Paso 7. Probar manualmente

No basta con probar lo permitido.

Debes probar:

- llamadas permitidas
- llamadas prohibidas
- extension de buzon
- salto al voicemail si no contestan

### Paso 8. Revisar la entrega

Al final revisa:

- nombres exactos de los ficheros
- que no has dejado basura de pruebas
- que el XML y el CSV tienen el nombre pedido
- que el log de SIPp existe

## Parte 4: Como modelar muchos terminales sin meterlos "a mano"

Tu supuesto aqui es correcto: si el examen es parecido al ejemplo, habra suficientes terminales como para que el enfoque correcto sea usar plantillas y una estructura repetible.

### 4.1. Que significa "no meterlos a mano"

No significa que Asterisk los genere solo.

Significa:

- no repetir todos los parametros completos en cada terminal
- usar templates para la parte comun
- escribir solo lo que cambia en cada terminal

Ejemplo:

```ini
[terminal-base](!)
type=endpoint
disallow=all
allow=ulaw,alaw,gsm
dtmf_mode=rfc4733
rtp_symmetric=yes
rewrite_contact=yes
context=from-student

[alumn-3](terminal-base)
auth=alumn-3
aors=alumn-3

[alumn-4](terminal-base)
auth=alumn-4
aors=alumn-4

[alumn-5](terminal-base)
auth=alumn-5
aors=alumn-5
```

Sigues declarando cada terminal, pero solo cambias lo minimo.

### 4.2. Cuando agrupar por rol

Si varios terminales comparten el mismo comportamiento:

- mismo `context`
- mismos codecs
- misma politica de red
- misma estructura de autenticacion

entonces usa una plantilla para ese rol.

Ejemplo:

```ini
[student-terminal](!)
type=endpoint
disallow=all
allow=ulaw,alaw,gsm
context=from-student
dtmf_mode=rfc4733
rtp_symmetric=yes
rewrite_contact=yes
```

Y luego:

```ini
[alumn-3](student-terminal)
auth=alumn-3
aors=alumn-3
```

## Parte 5: Como pensar el dialplan

Esta es la parte mas importante del examen.

### 5.1. Regla de oro

Las restricciones no se ponen "en el telefono".

Se ponen en el dialplan, usando contextos.

### 5.2. Como se controla quien puede llamar a quien

Cada endpoint tiene un:

```ini
context=from-alumn
```

Eso significa que cuando ese usuario marca un numero, Asterisk busca la extension marcada dentro de ese contexto.

Si no existe en ese contexto ni en contextos incluidos, la llamada no se puede hacer.

Por eso los contextos son la base de la seguridad del examen.

### 5.3. Estrategia correcta para el dialplan

Haz un contexto por rol y un contexto comun si hace falta.

Ejemplo:

```asterisk
[from-admin]
; lo que puede marcar admin

[from-prof]
; lo que puede marcar prof

[from-alumn]
; lo que puede marcar un alumno

[from-common]
; lo que comparten varios
```

Luego puedes hacer:

```asterisk
include => from-common
```

para no duplicar reglas.

### 5.4. Ejemplo mental con el examen tipo

Caso:

- `admin` extension `0`
- `prof` extension `22`
- `alumn-3`, `alumn-4`, `alumn-5` con extensiones `3`, `4`, `5`

Restricciones:

- admin y prof pueden llamar a alumnos
- alumnos y prof pueden llamar a admin
- alumnos pueden llamar a prof
- alumnos no pueden llamarse entre si

Traduccion a contextos:

- `from-admin`: solo extensiones de alumnos
- `from-prof`: admin y alumnos
- `from-alumn`: admin y prof

### 5.5. Como escribir una extension

Ejemplo:

```asterisk
exten => 22,1,Answer()
same => n,Dial(PJSIP/prof,10)
same => n,Hangup()
```

Que hace:

1. contesta
2. intenta llamar al endpoint `prof` durante 10 segundos
3. cuelga

### 5.6. Cuando usar patrones

Si hay varias extensiones parecidas, usa patrones.

Ejemplo para alumnos `3`, `4`, `5`, `6`:

```asterisk
exten => _[3-6],1,Answer()
same => n,Dial(PJSIP/alumn-${EXTEN},10)
same => n,Hangup()
```

Aqui:

- `_` indica patron
- `[3-6]` significa un digito entre 3 y 6
- `${EXTEN}` contiene el numero marcado

Si el usuario marca `4`, Asterisk llama a:

```text
PJSIP/alumn-4
```

### 5.7. Diferencia entre extension y nombre SIP

Esto es un punto donde mucha gente falla.

No tienen por que ser iguales.

Ejemplo:

- extension marcada: `3`
- nombre SIP del endpoint: `alumn-3`

Entonces no vale hacer:

```asterisk
Dial(PJSIP/${EXTEN},10)
```

porque eso intentaria llamar a `PJSIP/3`.

Tienes que hacer:

```asterisk
Dial(PJSIP/alumn-${EXTEN},10)
```

## Parte 6: Voicemail para examen

Si el examen lleva buzon de voz, piensa siempre en 4 pasos.

### 6.1. Paso 1: crear la entrada en `voicemail.conf`

```ini
[default]
admin => ,Administracion,,,
```

### 6.2. Paso 2: asociar el buzon al endpoint

En `pjsip.endpoint_custom.conf`:

```ini
[admin](admin-terminal)
auth=admin
aors=admin
context=from-admin
mailboxes=admin@default
```

### 6.3. Paso 3: redirigir llamadas no contestadas al buzon

En el dialplan:

```asterisk
exten => 0,1,Answer()
same => n,Dial(PJSIP/admin,10)
same => n,VoiceMail(admin@default)
same => n,Hangup()
```

Esto significa:

- si admin no descuelga en 10 segundos
- la llamada cae en el buzon

### 6.4. Paso 4: crear extension para consultar el buzon

```asterisk
exten => 9200,1,Answer()
same => n,VoiceMailMain(admin@default)
same => n,Hangup()
```

### 6.5. Como restringir quien puede escuchar el buzon

Si el enunciado dice que solo administracion puede escuchar el buzon:

- la extension `9200` debe existir solo en el contexto de admin
- no la pongas en contextos de alumnos o profesor

Ese detalle es importante.

## Parte 7: SIPp para el examen

La parte de SIPp suele ser la mas mecanica. Si llevas el guion, aqui no deberias perder tiempo.

### 7.1. Logica del registro SIP

El escenario tipico de registro es:

1. SIPp envia `REGISTER`
2. Asterisk responde `401 Unauthorized`
3. SIPp reenvia `REGISTER` con autenticacion
4. Asterisk responde `200 OK`

### 7.2. Escenario XML generico

Este es el patron correcto para usar con CSV:

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<!DOCTYPE scenario SYSTEM "sipp.dtd">

<scenario name="Basic registration">
  <send retrans="500">
    <![CDATA[
REGISTER sip:[remote_ip]:[remote_port] SIP/2.0
Via: SIP/2.0/[transport] [local_ip]:[local_port];branch=[branch]
From: sip:[field0]@[local_ip]:[local_port];tag=[pid]SIPpTag00[call_number]
To: sip:[field0]@[local_ip]:[local_port]
Call-ID: [call_id]
CSeq: [cseq] REGISTER
Contact: sip:[field0]@[local_ip]:[local_port]
Max-Forwards: 10
Expires: 120
User-Agent: SIPp/3smi
Content-Length: 0
    ]]>
  </send>

  <recv response="100" optional="true"/>
  <recv response="401" auth="true"/>

  <send retrans="500">
    <![CDATA[
REGISTER sip:[remote_ip]:[remote_port] SIP/2.0
Via: SIP/2.0/[transport] [local_ip]:[local_port];branch=[branch]
From: sip:[field0]@[local_ip]:[local_port];tag=[pid]SIPpTag00[call_number]
To: sip:[field0]@[local_ip]:[local_port]
Call-ID: [call_id]
CSeq: [cseq] REGISTER
Contact: sip:[field0]@[local_ip]:[local_port]
[field1]
Max-Forwards: 10
Expires: 120
User-Agent: SIPp/3smi
Content-Length: 0
    ]]>
  </send>

  <recv response="100" optional="true"/>
  <recv response="200"/>
</scenario>
```

### 7.3. CSV generico

```csv
SEQUENTIAL
admin;[authentication username=admin password=clave123]
prof;[authentication username=prof password=clave123]
alumn-3;[authentication username=alumn-3 password=clave123]
alumn-4;[authentication username=alumn-4 password=clave123]
alumn-5;[authentication username=alumn-5 password=clave123]
```

### 7.4. Comando generico

```bash
sipp <IP_PBX> -sf uac_register_examen.xml -inf register_examen.csv -m N -l N -i <IP_LOCAL> -trace_msg -trace_err
```

Donde:

- `-sf`: escenario XML
- `-inf`: fichero CSV
- `-m N`: numero total de escenarios a ejecutar
- `-l N`: numero de escenarios concurrentes
- `-trace_msg`: genera log de mensajes

### 7.5. Que revisar si falla SIPp

Si no sale `200 OK`:

- nombre de usuario mal
- password mal
- endpoint sin `auth` correcto
- `auth` sin `username` correcto
- `aor` inexistente
- nombre SIP de `field0` mal

## Parte 8: Errores tipicos que debes evitar

### 8.1. Mezclar extension y nombre SIP

Ejemplo erroneo:

- extension `3`
- endpoint `alumn-3`
- usas `Dial(PJSIP/3,10)`

Eso esta mal.

### 8.2. No reiniciar Asterisk

Si cambias configuracion y no haces restart, puedes perder mucho tiempo depurando algo que en realidad ya esta bien escrito.

### 8.3. Poner un `context` incorrecto

Si `prof` deberia estar en `from-prof` y lo dejas en `from-default`, el dialplan no se comportara como esperas.

### 8.4. Dejar accesible una extension sensible desde todos

Ejemplo:

- pones `9200` en un contexto comun
- entonces cualquiera escucha el buzon

### 8.5. Olvidar una de las tres piezas SIP

Si creas `endpoint` y `auth`, pero no `aor`, no registrara.

### 8.6. Hacer un patron demasiado amplio

Si solo deberian poder llamarse alumnos `3-5` y pones:

```asterisk
exten => _X,1,...
```

estas permitiendo mucho mas de lo pedido.

### 8.7. No probar llamadas prohibidas

No basta con verificar que las permitidas funcionan.

Si el examen va de restricciones, tienes que comprobar tambien que las no permitidas fallan.

## Parte 9: Fallos tipicos de registro y como depurarlos

Cuando un terminal no registra, casi siempre el problema esta en una de estas zonas:

- nombre SIP incorrecto
- `auth` incorrecto
- `aor` inexistente o mal enlazado
- password incorrecta
- escenario SIPp con campos mal montados

### 10.1. Falla la autenticacion

Sintoma:

- SIPp no llega al `200 OK`
- aparecen errores tras el `401`

Que revisar:

- `username` en `pjsip.auth_custom.conf`
- password en `pjsip.auth_custom.conf`
- contenido de `[field1]` en el CSV
- que `auth=<nombre>` en el endpoint apunte al bloque correcto

Ejemplo:

```ini
[admin](auth-base)
username=admin
```

y en endpoint:

```ini
[admin](terminal-base)
auth=admin
aors=admin
```

### 10.2. El endpoint existe pero no registra

Sintoma:

- `pjsip show endpoints` muestra el endpoint
- pero no aparece contacto en `pjsip show contacts`

Que revisar:

- que exista su bloque en `pjsip.aor_custom.conf`
- que `aors=<nombre>` del endpoint apunte al AOR correcto
- que Asterisk se haya reiniciado tras los cambios

### 10.3. Nombre SIP y extension confundidos

Sintoma:

- el terminal parece bien definido
- pero el registro o las llamadas no encajan con lo esperado

Que revisar:

- si el nombre del endpoint es `alumn-3`, el usuario SIP y el CSV deben usar `alumn-3`
- la extension numerica `3` es otra cosa distinta, usada en el dialplan

No confundas nunca:

- nombre SIP
- username de autenticacion
- extension telefonica

### 10.4. SIPp usa mal los campos del CSV

Sintoma:

- el XML esta bien, pero SIPp no autentica

Que revisar:

- que `[field0]` sea la identidad SIP correcta
- que `[field1]` contenga exactamente la linea de autenticacion
- que el CSV empiece con `SEQUENTIAL`

Ejemplo correcto:

```csv
SEQUENTIAL
admin;[authentication username=admin password=clave123]
```

### 10.5. Asterisk sigue leyendo configuracion vieja

Sintoma:

- has corregido el fichero
- pero el comportamiento no cambia

Que revisar:

- reiniciar Asterisk o el contenedor

Comando habitual:

```bash
sudo docker-compose restart
```

### 10.6. El endpoint no aparece ni siquiera en Asterisk

Sintoma:

- `pjsip show endpoint admin` no encuentra nada

Que revisar:

- error de sintaxis en el fichero
- bloque mal nombrado
- fichero no incluido
- cambios hechos en un archivo que Asterisk no esta cargando

Si usas ficheros auxiliares, comprueba que existe el `#include`.

### 10.7. Checklist de depuracion rapida

Si un registro falla, revisa en este orden:

1. Existe el endpoint?
2. Existe el AOR?
3. Existe el bloque auth?
4. Coinciden `auth=` y `aors=` con nombres reales?
5. Coincide el `username` con el CSV?
6. Coincide la password?
7. He reiniciado Asterisk?
8. Veo `200 OK` en SIPp?

## Parte 10: Estrategia de tiempo durante el examen

Una estrategia razonable:

1. Leer enunciado y convertirlo en tabla.
2. Crear SIP users con templates.
3. Reiniciar Asterisk.
4. Probar registros con SIPp.
5. Escribir contextos y dialplan.
6. Reiniciar Asterisk.
7. Probar llamadas permitidas.
8. Probar llamadas prohibidas.
9. Anadir voicemail o extras.
10. Revisar nombres de entrega.

No empieces por IVR, buzones o cosas "vistosas". Primero lo estructural.

## Parte 11: Plantilla de trabajo para cualquier examen

Rellena esta seccion al empezar.

### 10.1. Tabla inicial del examen

```text
TERMINALES
Nombre SIP:
Extension:
Contexto:
Password:

GRUPOS / ROLES
Rol 1:
Rol 2:
Rol 3:

PERMISOS
Rol 1 puede llamar a:
Rol 2 puede llamar a:
Rol 3 puede llamar a:

RESTRICCIONES
Rol 1 NO puede llamar a:
Rol 2 NO puede llamar a:
Rol 3 NO puede llamar a:

SERVICIOS ESPECIALES
Buzon para:
Extension de consulta:
IVR:
Horario:
Emergencias:

ENTREGA
Ficheros obligatorios:
XML SIPp:
CSV SIPp:
Logs:
```

## Parte 12: Plantilla tecnica de ficheros

Esta parte esta pensada para adaptar rapido durante el examen.

### 11.1. `pjsip.endpoint_custom.conf`

```ini
[terminal-base](!)
type=endpoint
disallow=all
allow=ulaw,alaw,gsm
dtmf_mode=rfc4733
rtp_symmetric=yes
rewrite_contact=yes
context=from-default

[admin](terminal-base)
auth=admin
aors=admin
context=from-admin
mailboxes=admin@default

[prof](terminal-base)
auth=prof
aors=prof
context=from-prof

[alumn-3](terminal-base)
auth=alumn-3
aors=alumn-3
context=from-alumn

[alumn-4](terminal-base)
auth=alumn-4
aors=alumn-4
context=from-alumn

[alumn-5](terminal-base)
auth=alumn-5
aors=alumn-5
context=from-alumn
```

Si hay mas alumnos, replicas el patron.

### 11.2. `pjsip.aor_custom.conf`

```ini
[aor-base](!)
type=aor
max_contacts=1
remove_existing=yes

[admin](aor-base)
[prof](aor-base)
[alumn-3](aor-base)
[alumn-4](aor-base)
[alumn-5](aor-base)
```

### 11.3. `pjsip.auth_custom.conf`

```ini
[auth-base](!)
type=auth
auth_type=userpass
password=clave123

[admin](auth-base)
username=admin

[prof](auth-base)
username=prof

[alumn-3](auth-base)
username=alumn-3

[alumn-4](auth-base)
username=alumn-4

[alumn-5](auth-base)
username=alumn-5
```

### 11.4. `voicemail.conf`

```ini
[default]
admin => ,Administracion,,,
```

### 11.5. `extensions_custom.conf`

```asterisk
[from-admin]
exten => _[3-5],1,Answer()
same => n,Dial(PJSIP/alumn-${EXTEN},10)
same => n,Hangup()

[from-prof]
exten => 0,1,Answer()
same => n,Dial(PJSIP/admin,10)
same => n,Hangup()

exten => _[3-5],1,Answer()
same => n,Dial(PJSIP/alumn-${EXTEN},10)
same => n,Hangup()

[from-alumn]
exten => 0,1,Answer()
same => n,Dial(PJSIP/admin,10)
same => n,VoiceMail(admin@default)
same => n,Hangup()

exten => 22,1,Answer()
same => n,Dial(PJSIP/prof,10)
same => n,Hangup()

exten => 9200,1,Answer()
same => n,VoiceMailMain(admin@default)
same => n,Hangup()
```

### 11.6. `uac_register_examen.xml`

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<!DOCTYPE scenario SYSTEM "sipp.dtd">

<scenario name="Basic registration">
  <send retrans="500">
    <![CDATA[
REGISTER sip:[remote_ip]:[remote_port] SIP/2.0
Via: SIP/2.0/[transport] [local_ip]:[local_port];branch=[branch]
From: sip:[field0]@[local_ip]:[local_port];tag=[pid]SIPpTag00[call_number]
To: sip:[field0]@[local_ip]:[local_port]
Call-ID: [call_id]
CSeq: [cseq] REGISTER
Contact: sip:[field0]@[local_ip]:[local_port]
Max-Forwards: 10
Expires: 120
User-Agent: SIPp/3smi
Content-Length: 0
    ]]>
  </send>

  <recv response="100" optional="true"/>
  <recv response="401" auth="true"/>

  <send retrans="500">
    <![CDATA[
REGISTER sip:[remote_ip]:[remote_port] SIP/2.0
Via: SIP/2.0/[transport] [local_ip]:[local_port];branch=[branch]
From: sip:[field0]@[local_ip]:[local_port];tag=[pid]SIPpTag00[call_number]
To: sip:[field0]@[local_ip]:[local_port]
Call-ID: [call_id]
CSeq: [cseq] REGISTER
Contact: sip:[field0]@[local_ip]:[local_port]
[field1]
Max-Forwards: 10
Expires: 120
User-Agent: SIPp/3smi
Content-Length: 0
    ]]>
  </send>

  <recv response="100" optional="true"/>
  <recv response="200"/>
</scenario>
```

### 11.7. `register_examen.csv`

```csv
SEQUENTIAL
admin;[authentication username=admin password=clave123]
prof;[authentication username=prof password=clave123]
alumn-3;[authentication username=alumn-3 password=clave123]
alumn-4;[authentication username=alumn-4 password=clave123]
alumn-5;[authentication username=alumn-5 password=clave123]
```

### 11.8. Comando SIPp

```bash
sipp <IP_PBX> -sf uac_register_examen.xml -inf register_examen.csv -m 5 -l 5 -i <IP_LOCAL> -trace_msg -trace_err
```

## Parte 13: Checklist final para antes de entregar

### Configuracion SIP

- Existe cada terminal en `endpoint`, `aor` y `auth`.
- Los nombres coinciden.
- Los `username` son correctos.
- El password es el esperado.
- El `context` de cada rol es el correcto.

### SIPp

- El XML usa `[field0]` y `[field1]`.
- El CSV tiene `SEQUENTIAL`.
- El numero de escenarios de `-m` coincide con el numero de terminales.
- El log de mensajes se ha generado.

### Dialplan

- Las llamadas permitidas funcionan.
- Las llamadas prohibidas no funcionan.
- Las extensiones especiales estan en el contexto correcto.
- Los patrones no son demasiado amplios.

### Voicemail

- Existe entrada en `voicemail.conf`.
- El endpoint tiene `mailboxes=...`.
- El dialplan usa `VoiceMail(...)`.
- La consulta usa `VoiceMailMain(...)`.

### Entrega

- Los ficheros tienen el nombre exacto que pide el examen.
- No falta el XML.
- No falta el CSV.
- No falta el log.
- No faltan capturas si las piden.

## Parte 14: Comandos esenciales de examen

Esta seccion esta pensada para localizar rapido los comandos que mas probablemente vayas a usar.

### 15.1. Reiniciar la centralita

```bash
sudo docker-compose restart
```

### 15.2. Entrar al contenedor

```bash
sudo docker exec -it izpbx bash
```

### 15.3. Entrar en la CLI de Asterisk

```bash
asterisk -r
```

### 15.4. Ver endpoints

```bash
pjsip show endpoints
```

### 15.5. Ver un endpoint concreto

```bash
pjsip show endpoint admin
```

### 15.6. Ver contactos registrados

```bash
pjsip show contacts
```

### 15.7. Lanzar SIPp con XML y CSV

```bash
sipp <IP_PBX> -sf uac_register_examen.xml -inf register_examen.csv -m N -l N -i <IP_LOCAL> -trace_msg -trace_err
```

### 15.8. Buscar una cadena en ficheros de Asterisk

```bash
grep -R "admin" /etc/asterisk
```

o desde el repo de datos persistidos:

```bash
grep -R "admin" data/izpbx/etc/asterisk
```

### 15.9. Ver fecha y hora del sistema

```bash
date
```

### 15.10. Ver la IP de la maquina

```bash
ip a
```

## Cierre

Si el examen se parece al ejemplo, no lo debes pensar como un problema nuevo cada vez.

Debes pensar asi:

1. Quienes son los roles?
2. Que terminales hay?
3. Como se registran?
4. Que contextos necesito?
5. Que permisos tengo que imponer?
6. Hay buzon de voz o alguna extension especial?

Si sigues ese orden, el examen queda convertido en una receta bastante mecanica.
