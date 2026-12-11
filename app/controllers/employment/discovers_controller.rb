class Employment::DiscoversController < ApplicationController
  def create
    results = Employment::Discover.new.call
    ok = results.count(&:ok?)
    redirect_to employment_root_path, notice: "Discover finished: #{ok}/#{results.size} boards OK"
  end
end
