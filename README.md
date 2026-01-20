# Homebrew Tools

Homebrew formula files for my tools.

## Installation

### Tap the repository

```bash
brew tap atkinchris/tools
```

### Install formulas

```bash
# Install ChameleonUltra CLI
brew install atkinchris/tools/chameleon-ultra

# Install other tools
brew install atkinchris/tools/kubesecrets
brew install atkinchris/tools/statslogger
```

## Installing from source (development)

```sh
cd Formula
brew install --build-from-source ./<FORMULA>.rb
```

## Available Formulas

- **chameleon-ultra**: Official CLI for the Chameleon Ultra RFID device
- **kubesecrets**: Kubernetes secrets management tool
- **statslogger**: Statistics logging utility
