import dalatdss.services.WeatherSyncService

class MySuite extends munit.FunSuite {
  test("classifyWeatherCode maps temperature and rainfall bands") {
    assertEquals(WeatherSyncService.classifyWeatherCode(18.0, 12.0), "heavy_rain")
    assertEquals(WeatherSyncService.classifyWeatherCode(16.0, 4.5), "mist_drizzle")
    assertEquals(WeatherSyncService.classifyWeatherCode(15.2, 0.4), "crisp_dry")
    assertEquals(WeatherSyncService.classifyWeatherCode(19.5, 0.5), "cool_clear")
  }
}
