require './foo'

ary = Array.new((ARGV[0] || 10).to_i) {|i| Foo.new(i)}

t = Time.now
ObjectSpace.each_object(Foo) do |obj|
  puts "found object: #{obj}"
end
puts "each_object: #{Time.now - t}"
