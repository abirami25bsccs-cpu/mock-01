/// Canonical storage is °C and litres; conversion happens only at the UI edge.
double celsiusToFahrenheit(double celsius) => celsius * 9 / 5 + 32;

double fahrenheitToCelsius(double fahrenheit) => (fahrenheit - 32) * 5 / 9;

double formatTemp(double celsius, {bool fahrenheit = false}) =>
    fahrenheit ? celsiusToFahrenheit(celsius) : celsius;

String tempUnitLabel({bool fahrenheit = false}) => fahrenheit ? '°F' : '°C';
