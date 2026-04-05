resource "azurerm_resource_group" "rg" {
  name     = var.rg_name
  location = "central india"
}

resource "azurerm_service_plan" "appplan" {
  count = 2
  name                = "webapp123-sp-${count.index}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  os_type             = "Linux"
  sku_name            = "F1"
}

resource "azurerm_linux_web_app" "webapp" {
  count               = 2
  name                = "webapp-123-wa-${count.index}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  service_plan_id     = azurerm_service_plan.appplan[count.index].id
  site_config {
    always_on = false
  }
  depends_on = [azurerm_service_plan.appplan]
}
