# KipuBank

Smart contract en Solidity que implementa una bóveda de depósito de ETH por usuario, con límite global de fondos y restricción en retiros por transacción.

## Descripción

KipuBank permite a cualquier usuario depositar ETH en su propia bóveda personal dentro del contrato.  
Las principales características son:

- **Depósitos personales**: cada usuario tiene su propio balance dentro del contrato.  
- **Límite global (`bankCap`)**: no se permite que la suma de todos los balances supere un máximo definido en el despliegue.  
- **Umbral por transacción (`withdrawLimitPerTx`)**: un usuario no puede retirar más de esta cantidad en una sola operación.  
- **Seguridad**:
  - Uso de `modifiers` para validar condiciones.
  - Errores personalizados (`error`) en vez de cadenas de texto.
  - Prevención de reentrancia mediante un guard (`nonReentrant`).
  - Transferencias nativas con `call` y verificación de éxito.
- **Eventos**: cada depósito y retiro exitoso emite un evento.  
- **Métricas**: se lleva registro de la cantidad de depósitos y retiros de cada usuario y del total global.

---

## Despliegue en Remix (Testnet Sepolia)

### Prerrequisitos
- Tener una cuenta de MetaMask configurada en la red **Sepolia Testnet**.
- Contar con ETH de prueba (faucet oficial: [https://sepoliafaucet.com/](https://sepoliafaucet.com/)).
- Acceso a [Remix IDE](https://remix.ethereum.org/).

### Pasos

1. Abrir [Remix IDE](https://remix.ethereum.org/).
2. Crear un archivo en la carpeta `contracts/` llamado `KipuBank.sol` y pegar el código del contrato.
3. Compilar:
   - Ir a la pestaña **Solidity Compiler**.
   - Seleccionar versión `0.8.30`.
   - Compilar el contrato.
4. Desplegar:
   - Ir a la pestaña **Deploy & Run Transactions**.
   - En **Environment**, seleccionar **Injected Provider - MetaMask** (esto conecta Remix con tu MetaMask).
   - Verifica que la red sea **Sepolia Testnet** en MetaMask.
   - En el formulario de despliegue, ingresar los parámetros del constructor:
     - `bankCap`: límite global de depósitos (ej: `100000000000000000000` para 100 ETH).
     - `withdrawLimitPerTx`: límite por transacción (ej: `1000000000000000000` para 1 ETH).
   - Hacer click en **Deploy** y confirmar la transacción en MetaMask.
5. Una vez desplegado, verás el contrato en la sección **Deployed Contracts** de Remix.
6. Interactúa con las funciones:
   - `deposit()` enviando ETH en el campo **Value**.
   - `withdraw(uint256 amount)` para retirar.
   - `getBalance(address)`, `getTotalBankBalance()` y `getUserStats(address)` para consultas.

---

## Interacción con el contrato

Una vez desplegado en **Sepolia Testnet** (o en tu red local), podés interactuar con las funciones del contrato desde **Remix** o cualquier interfaz compatible con Web3.

### Funciones principales

- **Depositar ETH**
  - Usa la función `deposit()`.
  - Antes de ejecutarla, escribe en el campo **Value** de Remix la cantidad de ETH (en wei) que querés depositar.
  - Ejemplo: Para depositar `0.5 ETH`, coloca `500000000000000000` (18 decimales).

- **Retirar ETH**
  - Usa la función `withdraw(uint256 amount)`.
  - Ingresa el monto en wei que querés retirar.
  - ⚠️ Si el monto excede el límite por transacción (`withdrawLimitPerTx`) o tu saldo, la transacción se revertirá.

- **Consultar balance personal**
  - Llama a `getBalance(address user)`.
  - Retorna el saldo en wei de la bóveda personal del usuario.

- **Consultar balance total del banco**
  - Llama a `getTotalBankBalance()`.
  - Retorna el total de ETH depositado en el contrato.

- **Consultar estadísticas de usuario**
  - Llama a `getUserStats(address user)`.
  - Retorna `(numDeposits, numWithdrawals)` indicando cuántos depósitos y retiros hizo el usuario.

### Eventos

El contrato emite eventos para facilitar el seguimiento:

- `Deposited(address indexed user, uint256 amount)` → cuando un usuario deposita ETH.
- `Withdrawn(address indexed user, uint256 amount)` → cuando un usuario retira ETH.

Podés verlos en la pestaña **Logs** de Remix o a través de exploradores como [Sepolia Etherscan](https://sepolia.etherscan.io/).

---

