require './object_walker'
require './foo'

ary = Array.new((ARGV[0] || 10).to_i) {|i| Foo.new(i)}

t = Time.now
ObjectWalker.walk_objects(Foo) do |obj|
  puts "found object: #{obj}"
end
puts "walk_objects: #{Time.now - t}"
