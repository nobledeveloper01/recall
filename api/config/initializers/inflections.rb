# Zeitwerk turns sm2.rb into Sm2. The algorithm is called SM-2, and naming it
# anything else in the code would be a small lie that spreads.
Rails.autoloaders.each do |autoloader|
  autoloader.inflector.inflect("sm2" => "SM2")
end
