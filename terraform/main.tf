terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
}

variable "location" {
  description = "Azure region for resources"
  type        = string
  default     = "eastasia"
}

# 1. Resource Group (A single container holding all our cloud resources)
resource "azurerm_resource_group" "cafe_rg" {
  name     = "cafe-rg"
  location = var.location
}

# 2. Virtual Network & Subnet
resource "azurerm_virtual_network" "cafe_vnet" {
  name                = "cafe-vnet"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.cafe_rg.location
  resource_group_name = azurerm_resource_group.cafe_rg.name
}

resource "azurerm_subnet" "cafe_subnet" {
  name                 = "cafe-subnet"
  resource_group_name  = azurerm_resource_group.cafe_rg.name
  virtual_network_name = azurerm_virtual_network.cafe_vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

# 3. Public IP Address
resource "azurerm_public_ip" "cafe_ip" {
  name                = "cafe-public-ip"
  location            = azurerm_resource_group.cafe_rg.location
  resource_group_name = azurerm_resource_group.cafe_rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
}

# 4. Firewall Rules (Open ONLY ports 22, 5000, and 5173)
resource "azurerm_network_security_group" "cafe_nsg" {
  name                = "cafe-nsg"
  location            = azurerm_resource_group.cafe_rg.location
  resource_group_name = azurerm_resource_group.cafe_rg.name

  security_rule {
    name                       = "Allow-SSH"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "Allow-Backend-5000"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "5000"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "Allow-Frontend-5173"
    priority                   = 120
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "5173"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

# 5. Network Interface connecting VM to Subnet + Public IP + Firewall
resource "azurerm_network_interface" "cafe_nic" {
  name                = "cafe-nic"
  location            = azurerm_resource_group.cafe_rg.location
  resource_group_name = azurerm_resource_group.cafe_rg.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.cafe_subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.cafe_ip.id
  }
}

resource "azurerm_network_interface_security_group_association" "cafe_nsg_assoc" {
  network_interface_id      = azurerm_network_interface.cafe_nic.id
  network_security_group_id = azurerm_network_security_group.cafe_nsg.id
}

# 6. Free-Tier Ubuntu Virtual Machine (Standard_B1s)
resource "azurerm_linux_virtual_machine" "cafe_vm" {
  name                = "cafe-vm"
  resource_group_name = azurerm_resource_group.cafe_rg.name
  location            = azurerm_resource_group.cafe_rg.location
  size                = "Standard_B2ats_v2"
  admin_username      = "azureuser"
  network_interface_ids = [
    azurerm_network_interface.cafe_nic.id,
  ]

  admin_ssh_key {
    username   = "azureuser"
    public_key = file("~/.ssh/cafe_azure_key.pub")
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
    disk_size_gb         = 30
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }
}

# 7. Print the Server IP & SSH command after creation
output "public_ip" {
  value = azurerm_public_ip.cafe_ip.ip_address
}

output "ssh_command" {
  value = "ssh -i ~/.ssh/cafe_azure_key azureuser@${azurerm_public_ip.cafe_ip.ip_address}"
}
