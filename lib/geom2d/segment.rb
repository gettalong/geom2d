# -*- frozen_string_literal: true -*-
#
#--
# geom2d - 2D Geometric Objects and Algorithms
# Copyright (C) 2018-2023 Thomas Leitner <t_leitner@gmx.at>
#
# This software may be modified and distributed under the terms
# of the MIT license.  See the LICENSE file for details.
#++

require 'geom2d'

module Geom2D

  # Represents a line segment.
  class Segment

    include Utils
    extend Utils

    # Returns the intersection of the segment from +p0+ to +e0+ with the segment from +p1+ to +e1+.
    #
    # See #intersect for details. This method is used to avoid creating segment objects when only
    # the points are available.
    def self.intersect(p0, e0, p1, e1)
      d0x = e0.x - p0.x
      d0y = e0.y - p0.y
      d1x = e1.x - p1.x
      d1y = e1.y - p1.y
      ex = p1.x - p0.x
      ey = p1.y - p0.y

      cross = (d0x * d1y - d1x * d0y).to_f # cross product of direction vectors

      precision = Utils.precision
      if cross.abs > precision # segments are not parallel
        # Allow the intersection point to lie slightly outside the segments so that touching
        # segments are found despite rounding errors.
        s = (ex * d1y - d1x * ey) / cross
        if s < 0.0 || s > 1.0
          return nil if (s < 0.0 ? -s : s - 1.0) * Math.hypot(d0x, d0y) > precision
          s = (s < 0.0 ? 0.0 : 1.0)
        end
        t = (ex * d0y - d0x * ey) / cross
        if t < 0.0 || t > 1.0
          return nil if (t < 0.0 ? -t : t - 1.0) * Math.hypot(d1x, d1y) > precision
        end

        result = Point.new(p0.x + s * d0x, p0.y + s * d0y)
        return case result
               when p0 then p0
               when e0 then e0
               when p1 then p1
               when e1 then e1
               else result
               end
      end

      return nil if (ex * d0y - d0x * ey).abs > precision # non-intersecting parallel segment lines

      # sort segment points by x-value, using the y-value for vertical segments
      p0, e0 = e0, p0 if point_compare(p0, e0) > 0
      p1, e1 = e1, p1 if point_compare(p1, e1) > 0
      if point_compare(p0, p1) > 0
        _p0, p1, e0, e1 = p1, p0, e1, e0
      end

      # p0 before or equal to p1
      if (cmp = point_compare(e0, p1)) < 0 # e0 before p1
        nil                                # no common point
      elsif point_compare(e1, e0) <= 0     # e1 before or equal to e0
        new(p1, e1)                        # p1-e1 inside p0-e0
      elsif cmp == 0                       # common endpoint p1=e0
        p1
      else
        new(p1, e0)                        # s1 overlaps end of s0
      end
    end

    # Compares the points +a+ and +b+ first by x- and then by y-coordinate.
    def self.point_compare(a, b)
      cmp = float_compare(a.x, b.x)
      cmp == 0 ? float_compare(a.y, b.y) : cmp
    end
    private_class_method :point_compare

    # The start point of the segment.
    attr_reader :start_point

    # The end point of the segment.
    attr_reader :end_point

    # Creates a new Segment from the start to the end point. The arguments are converted to proper
    # Geom2D::Point objects if needed.
    def initialize(start_point, end_point)
      @start_point = Geom2D::Point(start_point)
      @end_point = Geom2D::Point(end_point)
    end

    # Returns +true+ if the segment is degenerate, i.e. if it consists only of a point.
    def degenerate?
      @start_point == @end_point
    end

    # Returns +true+ if the segment is vertical.
    def vertical?
      float_equal(start_point.x, end_point.x)
    end

    # Returns +true+ if the segment is horizontal.
    def horizontal?
      float_equal(start_point.y, end_point.y)
    end

    # Returns the left-most bottom-most point of the segment (either the start or the end point).
    def min
      if start_point.x < end_point.x ||
          (float_equal(start_point.x, end_point.x) && start_point.y < end_point.y)
        start_point
      else
        end_point
      end
    end

    # Returns the right-most top-most point of the segment (either the start or the end point).
    def max
      if start_point.x > end_point.x ||
          (float_equal(start_point.x, end_point.x) && start_point.y > end_point.y)
        start_point
      else
        end_point
      end
    end

    # Returns the length of the segment.
    def length
      start_point.distance(end_point)
    end

    # Returns the direction vector of the segment as Geom2D::Point object.
    def direction
      end_point - start_point
    end

    # Returns the slope of the segment.
    #
    # If the segment is vertical, Float::INFINITY is returned.
    def slope
      if float_equal(start_point.x, end_point.x)
        Float::INFINITY
      else
        (end_point.y - start_point.y).to_f / (end_point.x - start_point.x)
      end
    end

    # Returns the y-intercept, i.e. the point on the y-axis where the segment does/would intercept
    # it.
    def y_intercept
      slope = self.slope
      if slope == Float::INFINITY
        nil
      else
        -start_point.x * slope + start_point.y
      end
    end

    # Reverses the start and end point.
    def reverse!
      @start_point, @end_point = @end_point, @start_point
    end

    # Returns the intersection of this segment with the given one:
    #
    # +nil+:: No intersections
    # Geom2D::Point:: Exactly one point
    # Geom2D::Segment:: The segment overlapping both other segments.
    def intersect(segment)
      self.class.intersect(start_point, end_point, segment.start_point, segment.end_point)
    end

    # Returns self.
    def +@
      self
    end

    # Returns the segment mirrored in the origin.
    def -@
      Segment.new(-start_point, -end_point)
    end

    # Adds the given vector (given as array or Geom2D::Point) to the segment, i.e. performs a
    # translation.
    def +(other)
      case other
      when Point, Array
        Segment.new(start_point + other, end_point + other)
      else
        raise ArgumentError, "Invalid argument class, must be Point"
      end
    end

    # Subtracts the given vector (given as array or Geom2D::Point) from the segment, i.e. performs a
    # translation.
    def -(other)
      case other
      when Point, Array
        Segment.new(start_point - other, end_point - other)
      else
        raise ArgumentError, "Invalid argument class, must be Point"
      end
    end

    # Compares this segment to the other, returning true if the end points match.
    def ==(other)
      return false unless other.kind_of?(Segment)
      start_point == other.start_point && end_point == other.end_point
    end

    def inspect # :nodoc:
      "Segment[#{start_point}-#{end_point}]"
    end
    alias to_s inspect

  end

end
