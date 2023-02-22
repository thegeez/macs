defmodule Scratch.Slugs do
  use Macs.DataCase # TODO no need for database test infra, only the code for unit tests

  require Macs.Util
  
  describe "slugify" do
    test "Slugify titles" do

      assert Macs.Util.slugify("Hello - World") == "hello_world"
      assert Macs.Util.slugify("Hello_World") == "hello_world"
      assert Macs.Util.slugify("that's all folks!") == "thats_all_folks"
    end
  end
end
