import 'configure_web_url_strategy_stub.dart'
    if (dart.library.html) 'configure_web_url_strategy_web.dart' as impl;

void configureWebUrlStrategyIfWeb() => impl.configureWebUrlStrategyIfWeb();
